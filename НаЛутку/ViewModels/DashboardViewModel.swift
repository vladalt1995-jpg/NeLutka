import Foundation
import Observation
import SwiftData

struct CategoryExpense: Identifiable, Equatable {
    let id: UUID
    let category: Category
    /// Положительная сумма расходов по категории.
    let amount: Decimal

    init(category: Category, amount: Decimal) {
        self.id = category.id
        self.category = category
        self.amount = amount
    }
}

/// Доход и расход за один календарный месяц для графика на дашборде.
struct MonthlyFlow: Identifiable, Equatable {
    /// Начало месяца.
    let month: Date
    /// Доходы месяца: все транзакции с amount > 0 плюс зарплаты из Salary, которых ещё нет транзакцией «Зарплата».
    let income: Decimal
    /// Положительная сумма расходов месяца: модули транзакций с amount < 0.
    let expenses: Decimal

    var id: Date { month }
    var net: Decimal { income - expenses }
}

enum UpcomingPaymentKind: Equatable {
    case loan
    case apartment
}

struct UpcomingPayment: Identifiable, Equatable {
    let id: UUID
    let title: String
    let date: Date
    let amount: Decimal
    let kind: UpcomingPaymentKind
}

@MainActor
@Observable
final class DashboardViewModel {
    private let modelContext: ModelContext

    private(set) var monthInterval: DateInterval = MonthWindow.interval(containing: Date())
    private(set) var monthBalance: Decimal = 0
    private(set) var monthIncome: Decimal = 0
    private(set) var monthExpenses: Decimal = 0
    private(set) var mandatoryPayments: Decimal = 0
    private(set) var availableToSpend: Decimal = 0
    /// Остаток на карте Т-Банка. Считается от заданного остатка, не из «Можно потратить».
    private(set) var accountBalance: Decimal = 0
    /// Сохранённая дата остатка. nil, пока пользователь не нажал «Сохранить».
    private(set) var savedOpeningDate: Date?
    var openingBalance: Decimal = 0
    var openingBalanceDate: Date = Date()
    /// Сумма ежемесячных платежей по незакрытым кредитам, которые уже начались.
    private(set) var loanBurden: Decimal = 0
    private(set) var totalLoanBalance: Decimal = 0
    private(set) var expensesByCategory: [CategoryExpense] = []
    private(set) var upcomingPayments: [UpcomingPayment] = []
    /// Последние месяцы по порядку, старый первым; последний элемент — текущий месяц.
    private(set) var monthlyFlows: [MonthlyFlow] = []

    /// Доля платежей к доходу месяца, 0…1. Это не деньги, поэтому здесь Double.
    var loanBurdenRatio: Double {
        guard monthIncome > 0 else { return 0 }
        let ratio = loanBurden / monthIncome
        let value = NSDecimalNumber(decimal: ratio).doubleValue
        guard value.isFinite, value > 0 else { return 0 }
        return min(value, 1.0)
    }

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadOpeningForm()
        reload()
        DataBus.shared.observe { [weak self] kind in
            if kind == .remote { self?.loadOpeningForm() }
            self?.reload()
        }
    }

    func saveOpeningBalance() {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        settings.openingBalance = openingBalance
        settings.openingBalanceDate = openingBalanceDate
        LocalStore.commit(modelContext)
    }

    func reload() {
        let interval = MonthWindow.interval(containing: Date())
        monthInterval = interval

        let transactions = (try? modelContext.fetch(FetchDescriptor<Transaction>())) ?? []
        let salaries = (try? modelContext.fetch(FetchDescriptor<Salary>())) ?? []
        let loans = (try? modelContext.fetch(FetchDescriptor<Loan>())) ?? []
        let apartment = (try? modelContext.fetch(FetchDescriptor<ApartmentExpense>())) ?? []
        let monthTransactions = transactions.filter { MonthWindow.contains($0.date, interval) }

        let salarySum = salaries
            .filter { MonthWindow.contains($0.date, interval) }
            .reduce(Decimal(0)) { $0 + $1.amount }
        let otherIncome = monthTransactions
            .filter { $0.amount > 0 && $0.category?.name != CalculationService.salaryCategoryName }
            .reduce(Decimal(0)) { $0 + $1.amount }
        let spent = monthTransactions
            .filter { $0.amount < 0 }
            .reduce(Decimal(0)) { $0 + (-$1.amount) }

        monthIncome = salarySum + otherIncome
        monthExpenses = spent
        monthBalance = monthIncome - monthExpenses

        let loanPayments = loans.reduce(Decimal(0)) { partial, loan in
            guard loan.startDate < interval.end, loan.remainingBalance > 0 else { return partial }
            return partial + loan.monthlyPayment
        }
        let rent = sum(apartment, .rent, interval)
        let electricity = sum(apartment, .electricity, interval)
        let zhku = sum(apartment, .zhku, interval)
        mandatoryPayments = loanPayments + rent + electricity + zhku
        loanBurden = loanPayments
        totalLoanBalance = loans.reduce(Decimal(0)) { $0 + $1.remainingBalance }

        let discretionary = CalculationService.discretionaryTotal(
            expenses: monthTransactions.map { ($0.category?.name, $0.amount) }
        )
        availableToSpend = CalculationService.availableToSpend(
            salariesReceived: salarySum,
            loanMonthlyPayments: loanPayments,
            rent: rent,
            electricity: electricity,
            zhku: zhku,
            discretionaryExpenses: discretionary
        )
        expensesByCategory = slices(from: monthTransactions)
        upcomingPayments = upcoming(loans: loans, apartment: apartment, interval: interval)

        monthlyFlows = Self.monthlyFlows(
            transactions: transactions.map { ($0.date, $0.amount, $0.category?.name) },
            salaries: salaries.map { ($0.date, $0.amount) }
        )

        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        savedOpeningDate = settings.openingBalanceDate
        accountBalance = CalculationService.accountBalance(
            openingBalance: settings.openingBalance,
            openingDate: settings.openingBalanceDate,
            transactions: transactions.map { ($0.date, $0.amount, $0.category?.name) },
            salaries: salaries.map { ($0.date, $0.amount) }
        )
    }

    /// Доход и расход за `months` последних месяцев (включая текущий), от старого к новому.
    /// Зарплата, которая уже лежит транзакцией «Зарплата» (тот же день и та же сумма), второй раз не считается.
    nonisolated static func monthlyFlows(
        transactions: [(date: Date, amount: Decimal, categoryName: String?)],
        salaries: [(date: Date, amount: Decimal)],
        months: Int = 6,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [MonthlyFlow] {
        guard months > 0 else { return [] }
        let currentStart = MonthWindow.interval(containing: now, calendar: calendar).start

        var flows: [MonthlyFlow] = []
        for offset in stride(from: months - 1, through: 0, by: -1) {
            guard let monthDate = calendar.date(byAdding: .month, value: -offset, to: currentStart) else { continue }
            let interval = MonthWindow.interval(containing: monthDate, calendar: calendar)

            var income = Decimal(0)
            var expenses = Decimal(0)
            var salaryTransactions: [(day: Date, amount: Decimal)] = []

            for transaction in transactions where MonthWindow.contains(transaction.date, interval) {
                if transaction.amount > 0 {
                    income += transaction.amount
                    if transaction.categoryName == CalculationService.salaryCategoryName {
                        salaryTransactions.append((calendar.startOfDay(for: transaction.date), transaction.amount))
                    }
                } else if transaction.amount < 0 {
                    expenses += -transaction.amount
                }
            }

            for salary in salaries where MonthWindow.contains(salary.date, interval) {
                let day = calendar.startOfDay(for: salary.date)
                if let index = salaryTransactions.firstIndex(where: { $0.day == day && $0.amount == salary.amount }) {
                    salaryTransactions.remove(at: index)
                    continue
                }
                income += salary.amount
            }

            flows.append(MonthlyFlow(month: interval.start, income: income, expenses: expenses))
        }
        return flows
    }

    private func loadOpeningForm() {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        openingBalance = settings.openingBalance
        openingBalanceDate = settings.openingBalanceDate ?? Date()
    }

    private func sum(_ expenses: [ApartmentExpense], _ type: ApartmentExpenseType, _ interval: DateInterval) -> Decimal {
        expenses
            .filter { $0.type == type && MonthWindow.contains($0.date, interval) }
            .reduce(Decimal(0)) { $0 + $1.amount }
    }

    private func slices(from transactions: [Transaction]) -> [CategoryExpense] {
        var buckets: [UUID: (Category, Decimal)] = [:]
        for transaction in transactions where transaction.amount < 0 {
            guard let category = transaction.category else { continue }
            let soFar = buckets[category.id]?.1 ?? 0
            buckets[category.id] = (category, soFar + (-transaction.amount))
        }
        return buckets.values
            .map { CategoryExpense(category: $0.0, amount: $0.1) }
            .filter { $0.amount > 0 }
            .sorted { $0.amount > $1.amount }
    }

    private func upcoming(loans: [Loan], apartment: [ApartmentExpense], interval: DateInterval) -> [UpcomingPayment] {
        var items: [UpcomingPayment] = []
        for loan in loans {
            guard let next = loan.payments.filter({ !$0.isPaid }).sorted(by: { $0.date < $1.date }).first else { continue }
            items.append(UpcomingPayment(id: next.id, title: loan.name, date: next.date, amount: next.amount, kind: .loan))
        }
        for expense in apartment where MonthWindow.contains(expense.date, interval) && expense.amount > 0 {
            items.append(
                UpcomingPayment(
                    id: expense.id,
                    title: expense.type.title,
                    date: expense.date,
                    amount: expense.amount,
                    kind: .apartment
                )
            )
        }
        return items.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date < rhs.date }
            return lhs.title < rhs.title
        }
    }
}
