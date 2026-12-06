import SwiftUI

@MainActor
struct LoanDetailView: View {
    @Environment(LoansViewModel.self) private var vm

    let loan: Loan
    var onClose: () -> Void
    var onEdit: () -> Void

    var body: some View {
        // График сортируется один раз за обновление, а не в каждом обращении.
        let schedule = loan.payments.sorted { $0.date < $1.date }

        ScreenContainer(
            title: loan.name,
            subtitle: "Ставка \(loan.interestRate.plain)% · срок \(loan.termMonths) мес.",
            trailing: {
                HStack(spacing: 10) {
                    PrimaryButton("Все кредиты", systemImage: "chevron.left", style: .secondary, action: onClose)
                    PrimaryButton("Изменить", systemImage: "pencil", action: onEdit)
                }
            },
            content: {
                summary(schedule: schedule)
                    .appearStagger(0)
                scheduleCard(schedule: schedule)
            }
        )
    }

    private func summary(schedule: [LoanPayment]) -> some View {
        let paid = loan.initialAmount - loan.remainingBalance
        let paidCount = schedule.filter(\.isPaid).count
        return VStack(alignment: .leading, spacing: 18) {
            Text("Остаток долга")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            MoneyText(
                amount: loan.remainingBalance,
                size: 48,
                weight: .bold,
                color: Theme.accentStrong,
                animatesChange: true
            )

            ProgressView(value: paid.ratio(of: loan.initialAmount))
                .tint(Theme.accent)
                .accessibilityLabel("Погашено")

            ColumnsLayout(minColumnWidth: 150, spacing: 16, maxColumns: 4) {
                stat("Сумма кредита", loan.initialAmount.rub)
                stat("Платёж в месяц", loan.monthlyPayment.rub)
                stat("Погашено", paid.rub)
                stat("Платежей внесено", "\(paidCount) из \(schedule.count)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: Theme.heroRadius, padding: 28, prominent: true)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 16, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func scheduleCard(schedule: [LoanPayment]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "График платежей", symbol: "calendar")

            if schedule.isEmpty {
                Text("График пока пуст. Задайте срок и сумму кредита, чтобы он появился.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                // Длинные графики (ипотека) строятся лениво.
                LazyVStack(spacing: 0) {
                    ForEach(Array(schedule.enumerated()), id: \.element.id) { index, payment in
                        paymentRow(payment, number: index + 1)
                        if index < schedule.count - 1 {
                            Divider().overlay(Theme.hairline)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func paymentRow(_ payment: LoanPayment, number: Int) -> some View {
        HStack(spacing: 14) {
            Text("\(number)")
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 32, alignment: .trailing)
            Text(payment.date.ruShort)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 8)
            MoneyText(amount: payment.amount, size: 15, weight: .medium)
            Button {
                vm.togglePaid(payment)
            } label: {
                Image(systemName: payment.isPaid ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(payment.isPaid ? Theme.icon : Theme.textSecondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(payment.isPaid ? "Отметить как неоплаченный" : "Отметить как оплаченный")
            .accessibilityLabel(payment.isPaid ? "Оплачено" : "Не оплачено")
        }
        .padding(.vertical, 8)
        .opacity(payment.isPaid ? 0.7 : 1)
    }
}
