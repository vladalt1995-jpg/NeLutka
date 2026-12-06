import SwiftUI
import Charts

/// Круговая диаграмма расходов по категориям с легендой.
struct ExpenseChartView: View {
    let items: [CategoryExpense]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    private var total: Decimal { items.reduce(0) { $0 + $1.amount } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle(text: "Расходы по категориям", symbol: "chart.pie")

            if items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "chart.pie")
                        .font(.system(size: 30))
                        .foregroundStyle(Theme.icon)
                    Text("Расходов в этом месяце пока нет")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 180)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: 24) {
                        chart
                            .frame(width: 190, height: 190)
                        legend
                            .frame(minWidth: 170)
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        chart
                            .frame(width: 190, height: 190)
                            .frame(maxWidth: .infinity)
                        legend
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassCard()
        .onAppear {
            guard !revealed else { return }
            if reduceMotion {
                revealed = true
            } else {
                withAnimation(.easeOut(duration: 0.9).delay(0.15)) { revealed = true }
            }
        }
    }

    private var chart: some View {
        Chart(items) { item in
            SectorMark(
                angle: .value("Сумма", revealed ? NSDecimalNumber(decimal: item.amount).doubleValue : 0.0001),
                innerRadius: .ratio(0.62),
                angularInset: 1.5
            )
            .cornerRadius(4)
            .foregroundStyle(Color(categoryColor: item.category.color))
        }
        .chartLegend(.hidden)
        .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: items)
        .accessibilityLabel("Расходы по категориям")
        .accessibilityValue(items.map { "\($0.category.name): \($0.amount.rub)" }.joined(separator: ", "))
        .overlay {
            VStack(spacing: 2) {
                Text("Всего")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                MoneyText(amount: total, size: 15)
                    .padding(.horizontal, 30)
            }
        }
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items.prefix(7)) { item in
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color(categoryColor: item.category.color))
                        .frame(width: 10, height: 10)
                    Text(item.category.name)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    MoneyText(amount: item.amount, size: 13, weight: .medium, color: Theme.textPrimary)
                }
            }
            if items.count > 7 {
                Text("и ещё \(items.count - 7)")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
