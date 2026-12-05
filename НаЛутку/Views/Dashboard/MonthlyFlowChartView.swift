import SwiftUI
import Charts

/// Доходы и расходы по месяцам: два столбца рядом, месяцы слева направо от старого к текущему.
/// Столбцы по очереди вырастают при появлении; при наведении курсора на месяц видны точные суммы.
struct MonthlyFlowChartView: View {
    let flows: [MonthlyFlow]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealedCount = 0
    @State private var selectedLabel: String?

    private enum Kind: String {
        case income = "Доходы"
        case expense = "Расходы"
    }

    private struct Point: Identifiable {
        let label: String
        let kind: Kind
        let amount: Double
        let index: Int
        var id: String { label + kind.rawValue }
    }

    private var labels: [String] {
        flows.map { Self.label(for: $0.month) }
    }

    private var points: [Point] {
        flows.enumerated().flatMap { index, flow in
            [
                Point(label: Self.label(for: flow.month), kind: .income, amount: Self.chartValue(flow.income), index: index),
                Point(label: Self.label(for: flow.month), kind: .expense, amount: Self.chartValue(flow.expenses), index: index)
            ]
        }
    }

    private var maxValue: Double {
        max(points.map(\.amount).max() ?? 0, 1) * 1.12
    }

    private var hasData: Bool {
        flows.contains { $0.income > 0 || $0.expenses > 0 }
    }

    /// Месяц, который показан в сводке: выбранный курсором или текущий (последний).
    private var shownFlow: MonthlyFlow? {
        if let selectedLabel, let match = flows.first(where: { Self.label(for: $0.month) == selectedLabel }) {
            return match
        }
        return flows.last
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: "Доходы и расходы по месяцам", symbol: "chart.bar.xaxis")
                Spacer()
                legend
            }

            if !hasData {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 30))
                        .foregroundStyle(Theme.accent)
                    Text("Пока нет доходов и расходов за последние месяцы")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 200)
            } else {
                if let shownFlow {
                    summary(for: shownFlow)
                }
                chart
                    .frame(height: 230)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .task(id: flows.count) { await reveal() }
        .accessibilityElement(children: .contain)
    }

    // MARK: - График

    private var chart: some View {
        Chart {
            ForEach(points) { point in
                BarMark(
                    x: .value("Месяц", point.label),
                    y: .value("Сумма", point.index < revealedCount ? point.amount : 0)
                )
                .position(by: .value("Тип", point.kind.rawValue))
                .foregroundStyle(gradient(for: point.kind))
                .cornerRadius(6)
                .opacity(selectedLabel == nil || selectedLabel == point.label ? 1 : 0.4)
            }
        }
        .chartLegend(.hidden)
        .chartXSelection(value: $selectedLabel)
        .chartYScale(domain: 0...maxValue)
        .chartXScale(domain: labels)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 4]))
                    .foregroundStyle(Theme.glassStroke)
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(Self.axisLabel(amount))
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let label = value.as(String.self) {
                        Text(label)
                            .font(.system(size: 12, weight: label == labels.last ? .semibold : .regular))
                            .foregroundStyle(label == labels.last ? Theme.textPrimary : Theme.textSecondary)
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.7), value: flows)
        .accessibilityLabel("График доходов и расходов по месяцам")
        .accessibilityValue(accessibilitySummary)
    }

    private func gradient(for kind: Kind) -> LinearGradient {
        let base: Color = kind == .income ? Theme.accent : Theme.expense
        return LinearGradient(
            colors: [base, base.opacity(0.55)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Сводка и легенда

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem("Доходы", color: Theme.accent)
            legendItem("Расходы", color: Theme.expense)
        }
    }

    private func legendItem(_ title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func summary(for flow: MonthlyFlow) -> some View {
        HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text(flow.month.ruMonthYear)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                MoneyText(
                    amount: flow.net,
                    size: 28,
                    weight: .bold,
                    color: flow.net < 0 ? Theme.expenseText : Theme.accentStrong,
                    signed: true
                )
                Text("разница за месяц")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 12)
            figure("Доходы", amount: flow.income, color: Theme.income, symbol: "arrow.down.left")
            figure("Расходы", amount: flow.expenses, color: Theme.expenseText, symbol: "arrow.up.right")
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: selectedLabel)
    }

    private func figure(_ title: String, amount: Decimal, color: Color, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            MoneyText(amount: amount, size: 17)
        }
    }

    // MARK: - Анимация появления

    private func reveal() async {
        let total = flows.count
        guard total > 0 else { return }
        if reduceMotion {
            revealedCount = total
            return
        }
        revealedCount = 0
        for step in 1...total {
            try? await Task.sleep(for: .milliseconds(110))
            if Task.isCancelled { return }
            withAnimation(.spring(duration: 0.75, bounce: 0.18)) {
                revealedCount = step
            }
        }
    }

    // MARK: - Форматирование

    private var accessibilitySummary: String {
        flows.map { flow in
            "\(flow.month.ruMonthYear): доходы \(flow.income.rub), расходы \(flow.expenses.rub)"
        }.joined(separator: "; ")
    }

    private static func label(for month: Date) -> String {
        let text = month.formatted(.dateTime.month(.abbreviated).locale(Money.locale))
        let trimmed = text.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return trimmed.prefix(1).uppercased() + trimmed.dropFirst()
    }

    /// Swift Charts строит оси на Double; сами суммы остаются Decimal и показываются через `rub`.
    private static func chartValue(_ amount: Decimal) -> Double {
        NSDecimalNumber(decimal: amount).doubleValue
    }

    private static func axisLabel(_ value: Double) -> String {
        Decimal(value).formatted(.number.notation(.compactName).locale(Money.locale))
    }
}
