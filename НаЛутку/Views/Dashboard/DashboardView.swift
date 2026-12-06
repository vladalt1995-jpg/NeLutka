import SwiftUI

@MainActor
struct DashboardView: View {
    @Environment(DashboardViewModel.self) private var vm
    var onNavigate: (SidebarItem) -> Void = { _ in }

    @State private var showExpenseEditor = false
    @State private var showIncomeEditor = false
    @State private var showSalaryEditor = false

    var body: some View {
        ScreenContainer(
            title: "Дашборд",
            subtitle: Date.now.ruMonthYear,
            trailing: { quickAdd },
            content: {
                ColumnsLayout(minColumnWidth: 320, maxColumns: 2) {
                    AccountBalanceCard(
                        balance: vm.accountBalance,
                        openingDate: vm.savedOpeningDate
                    )
                    .appearStagger(0)
                    AvailableToSpendCard(
                        available: vm.availableToSpend,
                        salaries: vm.monthSalaries,
                        mandatory: vm.mandatoryPayments,
                        discretionary: vm.discretionaryExpenses
                    )
                    .appearStagger(1)
                }

                ColumnsLayout(minColumnWidth: 300, maxColumns: 2) {
                    MonthBalanceCard(
                        balance: vm.monthBalance,
                        income: vm.monthIncome,
                        expenses: vm.monthExpenses
                    )
                    .appearStagger(2)
                    LoanBurdenCard(
                        burden: vm.loanBurden,
                        ratio: vm.loanBurdenRatio,
                        totalBalance: vm.totalLoanBalance,
                        monthIncome: vm.monthIncome,
                        onTap: { onNavigate(.loans) }
                    )
                    .appearStagger(3)
                }

                MonthlyFlowChartView(flows: vm.monthlyFlows)
                    .appearStagger(4)

                ColumnsLayout(minColumnWidth: 340, maxColumns: 2) {
                    ExpenseChartView(items: vm.expensesByCategory)
                        .appearStagger(5)
                    UpcomingPaymentsView(payments: vm.upcomingPayments)
                        .appearStagger(6)
                }
            }
        )
        .sheet(isPresented: $showExpenseEditor) {
            TransactionEditorView(transaction: nil, startsAsIncome: false)
        }
        .sheet(isPresented: $showIncomeEditor) {
            TransactionEditorView(transaction: nil, startsAsIncome: true)
        }
        .sheet(isPresented: $showSalaryEditor) {
            SalaryEditorView(salary: nil)
        }
    }

    private var quickAdd: some View {
        HStack(spacing: 10) {
            PrimaryButton("Расход", systemImage: "minus") { showExpenseEditor = true }
            PrimaryButton("Доход", systemImage: "plus", style: .secondary) { showIncomeEditor = true }
            PrimaryButton("Зарплата", systemImage: "banknote", style: .secondary) { showSalaryEditor = true }
        }
    }
}

/// Баланс месяца: доходы минус расходы.
struct MonthBalanceCard: View {
    let balance: Decimal
    let income: Decimal
    let expenses: Decimal

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Баланс месяца", symbol: "scalemass")
            MoneyText(
                amount: balance,
                size: 34,
                weight: .bold,
                color: balance < 0 ? Theme.expenseText : Theme.textPrimary,
                animatesChange: true
            )
            Divider().overlay(Theme.hairline)
            HStack(alignment: .top) {
                flow("Доходы", amount: income, symbol: "arrow.down.left", color: Theme.income)
                Spacer(minLength: 12)
                flow("Расходы", amount: expenses, symbol: "arrow.up.right", color: Theme.expenseText)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassCard()
    }

    private func flow(_ title: String, amount: Decimal, symbol: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                MoneyText(amount: amount, size: 15)
            }
        }
    }
}

/// Кредитная нагрузка: платежи в месяц, их доля от дохода и общий остаток долга.
struct LoanBurdenCard: View {
    let burden: Decimal
    let ratio: Double
    let totalBalance: Decimal
    let monthIncome: Decimal
    var onTap: () -> Void

    private var hasLoans: Bool { burden > 0 || totalBalance > 0 }

    private var ratioText: String {
        if monthIncome <= 0 { return "Доходов в этом месяце пока нет" }
        let percent = Int((ratio * 100).rounded())
        return ratio >= 1 ? "Платежи не меньше дохода" : "\(percent)% от дохода"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Кредитная нагрузка", symbol: "creditcard")

            if hasLoans {
                MoneyText(amount: burden, size: 34, weight: .bold, animatesChange: true)
                Text("платежей в месяц")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)

                ProgressView(value: min(max(ratio, 0), 1))
                    .tint(ratio > 0.5 ? Theme.expense : Theme.accent)
                    .accessibilityLabel("Доля дохода, уходящая на кредиты")
                    .accessibilityValue(ratioText)
                Text(ratioText)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)

                Divider().overlay(Theme.hairline)
                HStack {
                    Text("Общий остаток долга")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    MoneyText(amount: totalBalance, size: 15)
                }
            } else {
                Text("Кредитов нет")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Добавьте кредит в разделе «Кредиты», и здесь появится нагрузка.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassCard()
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Открыть кредиты")
    }
}

/// Остаток на карте. Рядом с «Можно потратить», но считается отдельно.
struct AccountBalanceCard: View {
    let balance: Decimal
    /// Дата, на которую задан остаток. nil — пользователь ещё не сохранял её.
    let openingDate: Date?

    private var isNegative: Bool { balance < 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "creditcard.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.icon)
                Text("На счету")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }

            MoneyText(
                amount: balance,
                size: 56,
                weight: .bold,
                color: isNegative ? Theme.expenseText : Theme.textPrimary,
                animatesChange: true
            )

            Text(caption)
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassCard(radius: Theme.heroRadius, padding: 28, prominent: true)
        .accessibilityElement(children: .combine)
    }

    private var caption: String {
        guard let openingDate else {
            return "Карта Т-Банка. Укажите в настройках, сколько сейчас на счету и с какой даты считать."
        }
        return "Карта Т-Банка. Учтены транзакции после \(openingDate.ruShort) и не позже сегодня. «Можно потратить» — это другой расчёт."
    }
}
