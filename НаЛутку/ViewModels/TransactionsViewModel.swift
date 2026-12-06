import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class TransactionsViewModel {
    private let modelContext: ModelContext
    private var stored: [Transaction] = []

    var dateFrom: Date? {
        didSet { publishFilter() }
    }
    var dateTo: Date? {
        didSet { publishFilter() }
    }
    var categoryFilter: Category? {
        didSet { publishFilter() }
    }

    /// Уже отфильтрованные, по убыванию даты. Список пересобирается при смене фильтра или reload, не при каждом чтении.
    private(set) var transactions: [Transaction] = []

    private(set) var categories: [Category] = []

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
        DataBus.shared.observe { [weak self] _ in
            self?.reload()
        }
    }

    func reload() {
        stored = (try? modelContext.fetch(FetchDescriptor<Transaction>())) ?? []
        let fetched = (try? modelContext.fetch(FetchDescriptor<Category>())) ?? []
        categories = fetched.sorted { lhs, rhs in
            if lhs.isIncome != rhs.isIncome { return !lhs.isIncome && rhs.isIncome }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
        publishFilter()
    }

    private func publishFilter() {
        let calendar = Calendar.current
        let from = dateFrom
        let to = dateTo
        let category = categoryFilter
        transactions = stored.filter { item in
            if let from, item.date < calendar.startOfDay(for: from) { return false }
            if let to {
                let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: to)) ?? to
                if item.date >= end { return false }
            }
            if let category, item.category?.id != category.id { return false }
            return true
        }
        .sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.createdAt > rhs.createdAt
        }
    }

    func add(amount: Decimal, date: Date, category: Category?, comment: String?) {
        let transaction = Transaction(
            amount: amount,
            date: date,
            category: category,
            comment: normalizedComment(comment),
            createdBy: authorName()
        )
        modelContext.insert(transaction)
        LocalStore.commit(modelContext)
    }

    func update(_ transaction: Transaction, amount: Decimal, date: Date, category: Category?, comment: String?) {
        transaction.amount = amount
        transaction.date = date
        transaction.category = category
        transaction.comment = normalizedComment(comment)
        transaction.updatedAt = SyncClock.now()
        LocalStore.commit(modelContext)
    }

    func delete(_ transaction: Transaction) {
        if categoryFilter?.id == transaction.category?.id {
            categoryFilter = nil
        }
        modelContext.delete(transaction)
        LocalStore.commit(modelContext)
    }

    func addCategory(name: String, icon: String, color: String, isIncome: Bool) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedIcon = icon.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedColor = color.trimmingCharacters(in: .whitespacesAndNewlines)
        let category = Category(
            name: trimmedName.isEmpty ? "Без названия" : trimmedName,
            icon: trimmedIcon.isEmpty ? "tag" : trimmedIcon,
            color: trimmedColor.isEmpty ? "серый" : trimmedColor,
            isIncome: isIncome
        )
        modelContext.insert(category)
        LocalStore.commit(modelContext)
    }

    func deleteCategory(_ category: Category) {
        if categoryFilter?.id == category.id {
            categoryFilter = nil
        }
        modelContext.delete(category)
        LocalStore.commit(modelContext)
    }

    private func authorName() -> String {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        let name = settings.husbandDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? Person.husband.fallbackName : name
    }
}
