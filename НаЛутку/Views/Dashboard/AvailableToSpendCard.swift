import SwiftUI

/// Главная карточка «Можно потратить»: стекло с сильным размытием и эвкалиптовой обводкой.
struct AvailableToSpendCard: View {
    let available: Decimal
    let income: Decimal
    let mandatory: Decimal
    let spent: Decimal

    private var isNegative: Bool { available < 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text("Можно потратить")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }

            Text(available.rub)
                .font(.system(size: 56, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(isNegative ? Theme.expenseText : Theme.accentStrong)
                .shadow(color: Theme.accent.opacity(0.25), radius: 12)

            Text(isNegative
                 ? "В этом месяце вы уже ушли в минус."
                 : "Зарплаты месяца за вычетом обязательных платежей и уже потраченного.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider().overlay(Theme.glassStroke)

            HStack(alignment: .top, spacing: 20) {
                breakdown("Зарплаты", amount: income)
                breakdown("Обязательные", amount: mandatory)
                breakdown("Потрачено", amount: spent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: Theme.heroRadius, padding: 28, prominent: true)
        .accessibilityElement(children: .combine)
    }

    private func breakdown(_ title: String, amount: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            MoneyText(amount: amount, size: 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
