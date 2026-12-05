import SwiftUI

@MainActor
struct LoanDetailView: View {
    @Environment(LoansViewModel.self) private var vm

    let loan: Loan
    var onClose: () -> Void
    var onEdit: () -> Void

    private var schedule: [LoanPayment] {
        loan.payments.sorted { $0.date < $1.date }
    }

    private var paidCount: Int { schedule.filter(\.isPaid).count }

    var body: some View {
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
                summary
                scheduleCard
            }
        )
    }

    private var summary: some View {
        let paid = loan.initialAmount - loan.remainingBalance
        return VStack(alignment: .leading, spacing: 18) {
            Text("Остаток долга")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            MoneyText(amount: loan.remainingBalance, size: 48, weight: .bold, color: Theme.accentStrong)

            ProgressView(value: paid.ratio(of: loan.initialAmount))
                .tint(Theme.accent)
                .accessibilityLabel("Погашено")

            HStack(alignment: .top, spacing: 20) {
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
            Text(value)
                .font(.system(size: 16, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var scheduleCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "График платежей", symbol: "calendar")

            if schedule.isEmpty {
                Text("График пока пуст.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(schedule.enumerated()), id: \.offset) { index, payment in
                        HStack(spacing: 14) {
                            Text("\(index + 1)")
                                .font(.system(size: 13, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textSecondary)
                                .frame(width: 28, alignment: .trailing)
                            Text(payment.date.ruShort)
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            MoneyText(amount: payment.amount, size: 15, weight: .medium)
                            Button {
                                vm.togglePaid(payment)
                            } label: {
                                Image(systemName: payment.isPaid ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundStyle(payment.isPaid ? Theme.accent : Theme.textSecondary)
                            }
                            .buttonStyle(.plain)
                            .help(payment.isPaid ? "Отметить как неоплаченный" : "Отметить как оплаченный")
                            .accessibilityLabel(payment.isPaid ? "Оплачено" : "Не оплачено")
                        }
                        .padding(.vertical, 10)
                        .opacity(payment.isPaid ? 0.75 : 1)
                        if index < schedule.count - 1 {
                            Divider().overlay(Theme.glassStroke)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
