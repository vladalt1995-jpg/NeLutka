import SwiftUI

/// Ближайшие платежи: кредиты и квартира.
struct UpcomingPaymentsView: View {
    let payments: [UpcomingPayment]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Ближайшие платежи", symbol: "calendar")

            if payments.isEmpty {
                Text("Ближайших платежей нет")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                VStack(spacing: 12) {
                    ForEach(payments.prefix(6)) { payment in
                        HStack(spacing: 12) {
                            CategoryIcon(symbol: symbol(for: payment.kind), size: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(payment.title)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(1)
                                Text(payment.date.ruShort)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer(minLength: 8)
                            MoneyText(amount: payment.amount, size: 15)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassCard()
    }

    private func symbol(for kind: UpcomingPaymentKind) -> String {
        switch kind {
        case .loan: return "creditcard"
        case .apartment: return "house"
        }
    }
}
