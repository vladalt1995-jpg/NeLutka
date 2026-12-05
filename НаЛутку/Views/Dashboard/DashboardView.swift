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
                HStack(alignment: .top, spacing: Theme.spacing) {
                    AccountBalanceCard(
                        balance: vm.accountBalance,
                        openingDate: vm.savedOpeningDate
                    )
                    AvailableToSpendCard(
                        available: vm.availableToSpend,
                        income: vm.monthIncome,
                        mandatory: vm.mandatoryPayments,
                        spent: vm.monthExpenses
                    )
                }

                HStack(alignment: .top, spacing: Theme.spacing) {
                    balanceCard
                    loanBurdenCard
                }

                MonthlyFlowChartView(flows: vm.monthlyFlows)

                HStack(alignment: .top, spacing: Theme.spacing) {
                    ExpenseChartView(items: vm.expensesByCategory)
                    UpcomingPaymentsView(payments: vm.upcomingPayments)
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

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Баланс месяца", symbol: "scalemass")
            MoneyText(
                amount: vm.monthBalance,
                size: 34,
                weight: .bold,
                color: vm.monthBalance < 0 ? Theme.expenseText : Theme.textPrimary
            )
            Divider().overlay(Theme.glassStroke)
            HStack {
                flow("Доходы", amount: vm.monthIncome, symbol: "arrow.down.left", color: Theme.income)
                Spacer()
                flow("Расходы", amount: vm.monthExpenses, symbol: "arrow.up.right", color: Theme.expenseText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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

    private var loanBurdenCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Кредитная нагрузка", symbol: "creditcard")
            MoneyText(amount: vm.loanBurden, size: 34, weight: .bold)
            Text("платежей в месяц")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)

            ProgressView(value: min(max(vm.loanBurdenRatio, 0), 1))
                .tint(vm.loanBurdenRatio > 0.5 ? Theme.expense : Theme.accent)
                .accessibilityLabel("Доля дохода, уходящая на кредиты")
            Text("\(Int((vm.loanBurdenRatio * 100).rounded()))% от дохода")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)

            Divider().overlay(Theme.glassStroke)
            HStack {
                Text("Общий остаток долга")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                MoneyText(amount: vm.totalLoanBalance, size: 15)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .onTapGesture { onNavigate(.loans) }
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
                    .foregroundStyle(Theme.accent)
                Text("На счету")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }

            Text(balance.rub)
                .font(.system(size: 56, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(isNegative ? Theme.expenseText : Theme.textPrimary)

            Text(caption)
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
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
