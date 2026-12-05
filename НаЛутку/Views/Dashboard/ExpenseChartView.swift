import SwiftUI
import Charts

/// Круговая диаграмма расходов по категориям с легендой.
struct ExpenseChartView: View {
    let items: [CategoryExpense]

    private var total: Decimal { items.reduce(0) { $0 + $1.amount } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionTitle(text: "Расходы по категориям", symbol: "chart.pie")

            if items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "chart.pie")
                        .font(.system(size: 30))
                        .foregroundStyle(Theme.accent)
                    Text("Расходов в этом месяце пока нет")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 180)
            } else {
                HStack(alignment: .center, spacing: 24) {
                    chart
                        .frame(width: 190, height: 190)
                    legend
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var chart: some View {
        Chart(items) { item in
            SectorMark(
                angle: .value("Сумма", NSDecimalNumber(decimal: item.amount).doubleValue),
                innerRadius: .ratio(0.62),
                angularInset: 1.5
            )
            .cornerRadius(4)
            .foregroundStyle(Color(categoryColor: item.category.color))
        }
        .chartLegend(.hidden)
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
