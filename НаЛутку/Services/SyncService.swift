import Darwin
import Foundation
import Observation
import SwiftData

enum SyncStatus: Equatable {
    case notConfigured
    case idle
    case syncing
    case synced
    case error(String)
}

extension SyncStatus {
    var message: String {
        switch self {
        case .notConfigured:
            "Папка синхронизации не выбрана. Данные только на этом Mac."
        case .idle:
            "Папка выбрана, синхронизация ещё не выполнялась."
        case .syncing:
            "Синхронизация…"
        case .synced:
            "Синхронизировано"
        case .error(let text):
            text
        }
    }
}

/// Общий файл `НаЛутку.json` в папке, которую пользователь выбрал в iCloud Drive.
/// Закладка security-scoped хранится только локально. Конфликт: побеждает снимок с более поздним `updatedAt`.
/// Если своих операций ещё нет, уже существующий файл не затирается.
@MainActor
@Observable
final class SyncService {
    static var shared: SyncService?

    private let modelContext: ModelContext
    private var securityScopedURL: URL?
    private var isAccessing = false
    private var presenter: SyncFilePresenter?
    private var directorySource: DispatchSourceFileSystemObject?
    private var pendingSync: Task<Void, Never>?
    private var statusObservers: [() -> Void] = []
    private var isApplying = false
    private var isSyncing = false
    private var needsAnotherSync = false
    private var pendingPush: Task<Void, Never>?
    /// Координация файла не на главном потоке: iCloud может отвечать долго.
    private let ioQueue = DispatchQueue(label: "dev.guanodev.nalutku.sync-io", qos: .utility)

    private(set) var status: SyncStatus = .notConfigured
    private(set) var lastSyncDate: Date?
    private(set) var folderName: String?
    private(set) var statusMessage: String = SyncStatus.notConfigured.message

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func observeStatus(_ handler: @escaping () -> Void) {
        statusObservers.append(handler)
    }

    func restoreFolder() {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        lastSyncDate = settings.lastSyncDate
        guard let bookmark = settings.syncFolderBookmark else {
            publish(.notConfigured, SyncStatus.notConfigured.message)
            return
        }
        if activate(bookmark: bookmark) {
            publish(.idle, "Папка «\(folderName ?? "")» подключена.")
        }
    }

    func selectFolder(_ url: URL) {
        let started = url.startAccessingSecurityScopedResource()
        defer {
            if started { url.stopAccessingSecurityScopedResource() }
        }
        do {
            let bookmark = try url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            let settings = SettingsStore.fetchOrCreate(in: modelContext)
            settings.syncFolderBookmark = bookmark
            try modelContext.save()
            guard activate(bookmark: bookmark) else { return }
            publish(.idle, "Папка «\(folderName ?? "")» выбрана.")
            syncNow()
        } catch {
            publish(.error(localKeepMessage("Не удалось запомнить папку")), localKeepMessage("Не удалось запомнить папку"))
        }
    }

    /// Только чтение: подтянуть более новый файл, ничего не записывая.
    func importRemoteIfPresent() {
        reconcile(push: false)
    }

    func syncNow() {
        pendingPush?.cancel()
        pendingPush = nil
        if isSyncing {
            needsAnotherSync = true
            return
        }
        isSyncing = true
        defer {
            isSyncing = false
            if needsAnotherSync {
                needsAnotherSync = false
                syncNow()
            }
        }
        reconcile(push: true)
    }

    func noteLocalEdit() {
        guard !isApplying else { return }
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        settings.dataUpdatedAt = SyncClock.now()
        try? modelContext.save()
        // Несколько правок подряд пишут файл один раз, а не на каждое сохранение.
        pendingPush?.cancel()
        pendingPush = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard let self, !Task.isCancelled else { return }
            self.syncNow()
        }
    }

    func fail(_ message: String) {
        publish(.error(message), message)
    }

    private func reconcile(push: Bool) {
        guard let directory = securityScopedURL else {
            publish(.notConfigured, SyncStatus.notConfigured.message)
            return
        }
        publish(.syncing, SyncStatus.syncing.message)
        do {
            let remote = try readSnapshot(in: directory)
            let settings = SettingsStore.fetchOrCreate(in: modelContext)
            if let remote {
                if remote.schemaVersion > SyncSnapshot.currentSchemaVersion {
                    let message = "Файл синхронизации из более новой версии. Локальные данные не перезаписаны."
                    publish(.error(message), message)
                    return
                }
                let remoteHasWork = Self.snapshotHasUserData(remote)
                let localHasWork = Self.localHasUserData(modelContext)
                let remoteIsNewer = remote.updatedAt.timeIntervalSince(settings.dataUpdatedAt) > 0.0005
                let localIsNewer = settings.dataUpdatedAt.timeIntervalSince(remote.updatedAt) > 0.0005
                // Чистая установка не должна затирать уже живущий семейный файл.
                if remoteHasWork && !localHasWork {
                    try apply(remote)
                    publish(.synced, SyncStatus.synced.message, touchSyncDate: true)
                    return
                }
                if remoteIsNewer {
                    try apply(remote)
                    publish(.synced, SyncStatus.synced.message, touchSyncDate: true)
                    return
                }
                if localIsNewer {
                    if push {
                        try writeSnapshot(makeSnapshot(), to: directory)
                        publish(.synced, SyncStatus.synced.message, touchSyncDate: true)
                    } else {
                        publish(.idle, "Есть локальные изменения, которые ещё не записаны в общий файл.")
                    }
                    return
                }
                publish(.synced, SyncStatus.synced.message, touchSyncDate: true)
                return
            }
            if push {
                try writeSnapshot(makeSnapshot(), to: directory)
                publish(.synced, SyncStatus.synced.message, touchSyncDate: true)
            } else {
                publish(.idle, "В папке ещё нет файла \(SyncFile.name).")
            }
        } catch {
            let message = localKeepMessage("Не удалось синхронизировать файл")
            publish(.error(message), message)
        }
    }

    private func activate(bookmark data: Data) -> Bool {
        stopAccess()
        var stale = false
        do {
            let url = try URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            )
            guard url.startAccessingSecurityScopedResource() else {
                let message = "iCloud Drive недоступен. Данные сохранены локально на этом Mac."
                publish(.error(message), message)
                return false
            }
            isAccessing = true
            securityScopedURL = url
            folderName = url.lastPathComponent
            if stale, let refreshed = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil) {
                let settings = SettingsStore.fetchOrCreate(in: modelContext)
                settings.syncFolderBookmark = refreshed
                try? modelContext.save()
            }
            startWatching(directory: url)
            return true
        } catch {
            let message = "iCloud Drive недоступен. Данные сохранены локально на этом Mac."
            publish(.error(message), message)
            return false
        }
    }

    private func stopAccess() {
        stopWatching()
        if isAccessing, let securityScopedURL {
            securityScopedURL.stopAccessingSecurityScopedResource()
        }
        isAccessing = false
        securityScopedURL = nil
    }

    private func startWatching(directory: URL) {
        let fileURL = directory.appendingPathComponent(SyncFile.name, isDirectory: false)
        let presenter = SyncFilePresenter(fileURL: fileURL)
        presenter.onChange = { [weak self] in
            Task { @MainActor in
                self?.handleExternalChange()
            }
        }
        self.presenter = presenter
        NSFileCoordinator.addFilePresenter(presenter)

        let descriptor = open(directory.path, O_EVTONLY)
        guard descriptor >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.write, .rename, .delete, .extend],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            Task { @MainActor in
                self?.handleExternalChange()
            }
        }
        source.setCancelHandler {
            close(descriptor)
        }
        source.resume()
        directorySource = source
    }

    private func stopWatching() {
        pendingSync?.cancel()
        pendingSync = nil
        if let presenter {
            NSFileCoordinator.removeFilePresenter(presenter)
        }
        presenter = nil
        directorySource?.cancel()
        directorySource = nil
    }

    private func handleExternalChange() {
        guard !isApplying else { return }
        pendingSync?.cancel()
        pendingSync = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            self.syncNow()
        }
    }

    private func readSnapshot(in directory: URL) throws -> SyncSnapshot? {
        let fileURL = directory.appendingPathComponent(SyncFile.name, isDirectory: false)
        let data = try coordinatedRead(fileURL)
        guard let data else { return nil }
        return try SyncFile.decode(data)
    }

    private func writeSnapshot(_ snapshot: SyncSnapshot, to directory: URL) throws {
        let fileURL = directory.appendingPathComponent(SyncFile.name, isDirectory: false)
        let data = try SyncFile.encode(snapshot)
        try coordinatedWrite(data, to: fileURL)
    }

    private func coordinatedRead(_ fileURL: URL) throws -> Data? {
        var result: Result<Data?, Error>!
        ioQueue.sync {
            result = Result { try Self.readFile(fileURL) }
        }
        return try result.get()
    }

    private func coordinatedWrite(_ data: Data, to fileURL: URL) throws {
        var result: Result<Void, Error>!
        ioQueue.sync {
            result = Result { try Self.writeFile(data, to: fileURL) }
        }
        try result.get()
    }

    private nonisolated static func readFile(_ fileURL: URL) throws -> Data? {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDirectory), !isDirectory.boolValue else {
            return nil
        }
        var data: Data?
        var caught: Error?
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(readingItemAt: fileURL, options: [], error: &coordinationError) { url in
            do {
                data = try Data(contentsOf: url)
            } catch {
                caught = error
            }
        }
        if let coordinationError { throw coordinationError }
        if let caught { throw caught }
        return data
    }

    private nonisolated static func writeFile(_ data: Data, to fileURL: URL) throws {
        var caught: Error?
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(writingItemAt: fileURL, options: .forReplacing, error: &coordinationError) { url in
            do {
                try data.write(to: url, options: .atomic)
            } catch {
                caught = error
            }
        }
        if let coordinationError { throw coordinationError }
        if let caught { throw caught }
    }

    private func makeSnapshot() -> SyncSnapshot {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        let categories = fetch(Category.self).map {
            CategoryRecord(
                id: $0.id,
                name: $0.name,
                icon: $0.icon,
                color: $0.color,
                isIncome: $0.isIncome,
                createdAt: $0.createdAt,
                updatedAt: $0.updatedAt
            )
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }

        let transactions = fetch(Transaction.self).map {
            TransactionRecord(
                id: $0.id,
                amount: $0.amount,
                date: $0.date,
                categoryID: $0.category?.id,
                comment: $0.comment,
                createdBy: $0.createdBy,
                createdAt: $0.createdAt,
                updatedAt: $0.updatedAt
            )
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }

        let salaries = fetch(Salary.self).map {
            SalaryRecord(
                id: $0.id,
                person: $0.person.rawValue,
                date: $0.date,
                amount: $0.amount,
                comment: $0.comment,
                createdAt: $0.createdAt,
                updatedAt: $0.updatedAt
            )
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }

        let loans = fetch(Loan.self).map { loan in
            let payments = loan.payments.map {
                LoanPaymentRecord(id: $0.id, date: $0.date, amount: $0.amount, isPaid: $0.isPaid)
            }
            .sorted { $0.date < $1.date }
            return LoanRecord(
                id: loan.id,
                name: loan.name,
                initialAmount: loan.initialAmount,
                interestRate: loan.interestRate,
                termMonths: loan.termMonths,
                monthlyPayment: loan.monthlyPayment,
                startDate: loan.startDate,
                remainingBalance: loan.remainingBalance,
                createdAt: loan.createdAt,
                updatedAt: loan.updatedAt,
                payments: payments
            )
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }

        let apartment = fetch(ApartmentExpense.self).map {
            ApartmentExpenseRecord(
                id: $0.id,
                type: $0.type.rawValue,
                date: $0.date,
                amount: $0.amount,
                previousReading: $0.previousReading,
                currentReading: $0.currentReading,
                tariff: $0.tariff,
                createdAt: $0.createdAt,
                updatedAt: $0.updatedAt
            )
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }

        let goals = fetch(SavingsGoal.self).map {
            SavingsGoalRecord(
                id: $0.id,
                name: $0.name,
                targetAmount: $0.targetAmount,
                currentAmount: $0.currentAmount,
                icon: $0.icon,
                color: $0.color,
                createdAt: $0.createdAt,
                updatedAt: $0.updatedAt
            )
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }

        return SyncSnapshot(
            schemaVersion: SyncSnapshot.currentSchemaVersion,
            updatedAt: settings.dataUpdatedAt,
            settings: SettingsRecord(
                electricityTariff: settings.electricityTariff,
                husbandDisplayName: settings.husbandDisplayName,
                wifeDisplayName: settings.wifeDisplayName,
                openingBalance: settings.openingBalance,
                openingBalanceDate: settings.openingBalanceDate
            ),
            categories: categories,
            transactions: transactions,
            salaries: salaries,
            loans: loans,
            apartmentExpenses: apartment,
            savingsGoals: goals
        )
    }

    private func apply(_ snapshot: SyncSnapshot) throws {
        isApplying = true
        defer { isApplying = false }

        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        let bookmark = settings.syncFolderBookmark

        try modelContext.delete(model: Transaction.self)
        try modelContext.delete(model: Salary.self)
        try modelContext.delete(model: LoanPayment.self)
        try modelContext.delete(model: Loan.self)
        try modelContext.delete(model: ApartmentExpense.self)
        try modelContext.delete(model: SavingsGoal.self)
        try modelContext.delete(model: Category.self)
        try modelContext.save()

        var categoriesByID: [UUID: Category] = [:]
        for record in snapshot.categories {
            let category = Category(
                id: record.id,
                name: record.name,
                icon: record.icon,
                color: record.color,
                isIncome: record.isIncome,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt
            )
            modelContext.insert(category)
            categoriesByID[record.id] = category
        }

        for record in snapshot.transactions {
            let transaction = Transaction(
                id: record.id,
                amount: record.amount,
                date: record.date,
                category: record.categoryID.flatMap { categoriesByID[$0] },
                comment: record.comment,
                createdBy: record.createdBy,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt
            )
            modelContext.insert(transaction)
        }

        for record in snapshot.salaries {
            let salary = Salary(
                id: record.id,
                person: Person(rawValue: record.person) ?? .husband,
                date: record.date,
                amount: record.amount,
                comment: record.comment,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt
            )
            modelContext.insert(salary)
        }

        for record in snapshot.loans {
            let loan = Loan(
                id: record.id,
                name: record.name,
                initialAmount: record.initialAmount,
                interestRate: record.interestRate,
                termMonths: record.termMonths,
                monthlyPayment: record.monthlyPayment,
                startDate: record.startDate,
                remainingBalance: record.remainingBalance,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt
            )
            modelContext.insert(loan)
            var payments: [LoanPayment] = []
            for payment in record.payments {
                let item = LoanPayment(id: payment.id, date: payment.date, amount: payment.amount, isPaid: payment.isPaid)
                item.loan = loan
                modelContext.insert(item)
                payments.append(item)
            }
            loan.payments = payments
        }

        for record in snapshot.apartmentExpenses {
            let expense = ApartmentExpense(
                id: record.id,
                type: ApartmentExpenseType(rawValue: record.type) ?? .rent,
                date: record.date,
                amount: record.amount,
                previousReading: record.previousReading,
                currentReading: record.currentReading,
                tariff: record.tariff,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt
            )
            modelContext.insert(expense)
        }

        for record in snapshot.savingsGoals {
            let goal = SavingsGoal(
                id: record.id,
                name: record.name,
                targetAmount: record.targetAmount,
                currentAmount: record.currentAmount,
                icon: record.icon,
                color: record.color,
                createdAt: record.createdAt,
                updatedAt: record.updatedAt
            )
            modelContext.insert(goal)
        }

        settings.electricityTariff = snapshot.settings.electricityTariff
        settings.husbandDisplayName = snapshot.settings.husbandDisplayName
        settings.wifeDisplayName = snapshot.settings.wifeDisplayName
        settings.openingBalance = snapshot.settings.openingBalance
        settings.openingBalanceDate = snapshot.settings.openingBalanceDate
        settings.syncFolderBookmark = bookmark
        settings.dataUpdatedAt = snapshot.updatedAt
        settings.didSeedCategories = !snapshot.categories.isEmpty
        try modelContext.save()
        DataBus.shared.bump(.remote)
    }

    private func fetch<T: PersistentModel>(_ type: T.Type) -> [T] {
        (try? modelContext.fetch(FetchDescriptor<T>())) ?? []
    }

    static func snapshotHasUserData(_ snapshot: SyncSnapshot) -> Bool {
        !snapshot.transactions.isEmpty
            || !snapshot.salaries.isEmpty
            || !snapshot.loans.isEmpty
            || !snapshot.apartmentExpenses.isEmpty
            || !snapshot.savingsGoals.isEmpty
    }

    static func localHasUserData(_ context: ModelContext) -> Bool {
        hasAny(Transaction.self, in: context)
            || hasAny(Salary.self, in: context)
            || hasAny(Loan.self, in: context)
            || hasAny(ApartmentExpense.self, in: context)
            || hasAny(SavingsGoal.self, in: context)
    }

    private static func hasAny<T: PersistentModel>(_ type: T.Type, in context: ModelContext) -> Bool {
        var descriptor = FetchDescriptor<T>()
        descriptor.fetchLimit = 1
        let count = (try? context.fetch(descriptor).count) ?? 0
        return count > 0
    }

    private func publish(_ status: SyncStatus, _ message: String, touchSyncDate: Bool = false) {
        self.status = status
        statusMessage = message
        if touchSyncDate {
            let now = SyncClock.now()
            lastSyncDate = now
            let settings = SettingsStore.fetchOrCreate(in: modelContext)
            settings.lastSyncDate = now
            try? modelContext.save()
        }
        for observer in statusObservers {
            observer()
        }
    }

    private func localKeepMessage(_ prefix: String) -> String {
        "\(prefix). iCloud Drive недоступен или файл не прочитан — данные сохранены локально."
    }
}

final class SyncFilePresenter: NSObject, NSFilePresenter {
    var presentedItemURL: URL?
    let presentedItemOperationQueue: OperationQueue
    var onChange: (() -> Void)?

    init(fileURL: URL) {
        presentedItemURL = fileURL
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        queue.name = "nalutku.file-presenter"
        presentedItemOperationQueue = queue
        super.init()
    }

    func presentedItemDidChange() {
        let change = onChange
        DispatchQueue.main.async {
            change?()
        }
    }
}
