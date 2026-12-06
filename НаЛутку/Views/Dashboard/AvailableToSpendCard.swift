import SwiftUI

/// Главная карточка «Можно потратить»: стекло с сильным размытием и эвкалиптовой обводкой.
struct AvailableToSpendCard: View {
    let available: Decimal
    /// Зарплаты месяца — первое слагаемое формулы.
    let salaries: Decimal
    /// Кредиты, аренда, электричество и ЖКУ.
    let mandatory: Decimal
    /// Расходы месяца без категорий обязательств.
    let discretionary: Decimal

    private var isNegative: Bool { available < 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.icon)
                Text("Можно потратить")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }

            MoneyText(
                amount: available,
                size: 56,
                weight: .bold,
                color: isNegative ? Theme.expenseText : Theme.accentStrong,
                animatesChange: true
            )
            .shadow(color: Theme.accent.opacity(0.25), radius: 12)

            Text(isNegative
                 ? "В этом месяце вы уже ушли в минус."
                 : "Зарплаты месяца за вычетом обязательных платежей и уже потраченного.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider().overlay(Theme.hairline)

            HStack(alignment: .top, spacing: 20) {
                breakdown("Зарплаты", amount: salaries)
                breakdown("Обязательные", amount: mandatory)
                breakdown("Прочие расходы", amount: discretionary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
