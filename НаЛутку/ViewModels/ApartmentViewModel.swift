import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ApartmentViewModel {
    private let modelContext: ModelContext
    private var expenses: [ApartmentExpense] = []

    var rentAmount: Decimal = 0
    var zhkuAmount: Decimal = 0
    var electricityTariff: Decimal = 0
    var previousReading: Decimal = 0
    var currentReading: Decimal = 0

    /// current − previous, но не ниже нуля. Если счётчик ушёл назад, смотрите `readingError`.
    var consumption: Decimal {
        let delta = currentReading - previousReading
        return delta > 0 ? delta : 0
    }

    /// Произведение расхода и тарифа. При показаниях «назад» здесь 0, сумма в базу не пишется.
    var electricityAmount: Decimal {
        guard currentReading >= previousReading else { return 0 }
        return (currentReading - previousReading) * electricityTariff
    }

    var readingError: String? {
        guard currentReading < previousReading else { return nil }
        return "Текущие показания меньше предыдущих"
    }

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadForm()
        DataBus.shared.observe { [weak self] kind in
            guard kind == .remote else { return }
            self?.loadForm()
        }
    }

    func entries(of type: ApartmentExpenseType) -> [ApartmentExpense] {
        expenses.filter { $0.type == type }.sorted { $0.date > $1.date }
    }

    /// Пишет аренду, ЖКУ и тариф за текущий месяц. Электричество — только если показания не уменьшились.
    func save() {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        settings.electricityTariff = electricityTariff
        let interval = MonthWindow.interval(containing: Date())
        refreshExpenses()
        let all = expenses
        upsert(all, .rent, amount: rentAmount, previous: nil, current: nil, tariff: nil, interval: interval)
        upsert(all, .zhku, amount: zhkuAmount, previous: nil, current: nil, tariff: nil, interval: interval)
        if (try? CalculationService.electricityAmount(previous: previousReading, current: currentReading, tariff: electricityTariff)) != nil {
            let amount = (currentReading - previousReading) * electricityTariff
            upsert(
                all,
                .electricity,
                amount: amount,
                previous: previousReading,
                current: currentReading,
                tariff: electricityTariff,
                interval: interval
            )
        }
        refreshExpenses()
        LocalStore.commit(modelContext)
    }

    private func loadForm() {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        electricityTariff = settings.electricityTariff
        let interval = MonthWindow.interval(containing: Date())
        refreshExpenses()
        let all = expenses
        rentAmount = latest(all, .rent, interval)?.amount ?? 0
        zhkuAmount = latest(all, .zhku, interval)?.amount ?? 0
        if let meter = latest(all, .electricity, interval) {
            previousReading = meter.previousReading ?? 0
            currentReading = meter.currentReading ?? 0
        } else if let prior = all.filter({ $0.type == .electricity && $0.date < interval.start }).max(by: { $0.date < $1.date }) {
            let last = prior.currentReading ?? prior.previousReading ?? 0
            previousReading = last
            currentReading = last
        } else {
            previousReading = 0
            currentReading = 0
        }
    }

    private func refreshExpenses() {
        expenses = (try? modelContext.fetch(FetchDescriptor<ApartmentExpense>())) ?? []
    }

    private func latest(_ all: [ApartmentExpense], _ type: ApartmentExpenseType, _ interval: DateInterval) -> ApartmentExpense? {
        all.filter { $0.type == type && MonthWindow.contains($0.date, interval) }.max { $0.date < $1.date }
    }

    private func upsert(
        _ all: [ApartmentExpense],
        _ type: ApartmentExpenseType,
        amount: Decimal,
        previous: Decimal?,
        current: Decimal?,
        tariff: Decimal?,
        interval: DateInterval
    ) {
        if let existing = latest(all, type, interval) {
            existing.type = type
            existing.amount = amount
            existing.previousReading = previous
            existing.currentReading = current
            existing.tariff = tariff
            existing.updatedAt = SyncClock.now()
        } else {
            let created = ApartmentExpense(
                type: type,
                date: Date(),
                amount: amount,
                previousReading: previous,
                currentReading: current,
                tariff: tariff
            )
            modelContext.insert(created)
        }
    }
}
