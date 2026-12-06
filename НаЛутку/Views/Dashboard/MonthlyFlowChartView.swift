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

    /// Всё, что нужно графику, считается один раз за обновление body, а не при каждом обращении.
    private struct Model {
        let labels: [String]
        let points: [Point]
        let maxValue: Double
        let hasData: Bool

        init(flows: [MonthlyFlow]) {
            let labels = flows.map { MonthlyFlowChartView.label(for: $0.month) }
            var points: [Point] = []
            points.reserveCapacity(flows.count * 2)
            for (index, flow) in flows.enumerated() {
                points.append(Point(label: labels[index], kind: .income, amount: MonthlyFlowChartView.chartValue(flow.income), index: index))
                points.append(Point(label: labels[index], kind: .expense, amount: MonthlyFlowChartView.chartValue(flow.expenses), index: index))
            }
            self.labels = labels
            self.points = points
            self.maxValue = max(points.map(\.amount).max() ?? 0, 1) * 1.12
            self.hasData = flows.contains { $0.income > 0 || $0.expenses > 0 }
        }
    }

    var body: some View {
        let model = Model(flows: flows)

        VStack(alignment: .leading, spacing: 18) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    SectionTitle(text: "Доходы и расходы по месяцам", symbol: "chart.bar.xaxis")
                    Spacer(minLength: 12)
                    legend
                }
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(text: "Доходы и расходы по месяцам", symbol: "chart.bar.xaxis")
                    legend
                }
            }

            if !model.hasData {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 30))
                        .foregroundStyle(Theme.icon)
                    Text("Пока нет доходов и расходов за последние месяцы")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 200)
            } else {
                if let shown = shownFlow(model) {
                    summary(for: shown)
                }
                chart(model)
                    .frame(height: 230)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .task(id: model.hasData ? flows.count : 0) { await reveal() }
        .accessibilityElement(children: .contain)
    }

    /// Месяц для сводки: выбранный курсором или текущий (последний).
    private func shownFlow(_ model: Model) -> MonthlyFlow? {
        if let selectedLabel, let index = model.labels.firstIndex(of: selectedLabel), flows.indices.contains(index) {
            return flows[index]
        }
        return flows.last
    }

    // MARK: - График

    private func chart(_ model: Model) -> some View {
        Chart {
            ForEach(model.points) { point in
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
        .chartYScale(domain: 0...model.maxValue)
        .chartXScale(domain: model.labels)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 4]))
                    .foregroundStyle(Theme.hairline)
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
                        let isCurrent = label == model.labels.last
                        Text(label)
                            .font(.system(size: 12, weight: isCurrent ? .semibold : .regular))
                            .foregroundStyle(isCurrent ? Theme.textPrimary : Theme.textSecondary)
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.7), value: flows)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: selectedLabel)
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
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 24) {
                netBlock(for: flow)
                Spacer(minLength: 12)
                figure("Доходы", amount: flow.income, color: Theme.income, symbol: "arrow.down.left")
                figure("Расходы", amount: flow.expenses, color: Theme.expenseText, symbol: "arrow.up.right")
            }
            VStack(alignment: .leading, spacing: 12) {
                netBlock(for: flow)
                HStack(alignment: .top, spacing: 24) {
                    figure("Доходы", amount: flow.income, color: Theme.income, symbol: "arrow.down.left")
                    figure("Расходы", amount: flow.expenses, color: Theme.expenseText, symbol: "arrow.up.right")
                }
            }
        }
    }

    private func netBlock(for flow: MonthlyFlow) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(flow.month.ruMonthYear)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            MoneyText(
                amount: flow.net,
                size: 28,
                weight: .bold,
                color: flow.net < 0 ? Theme.expenseText : Theme.accentStrong,
                signed: true,
                animatesChange: true
            )
            Text("разница за месяц")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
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
            MoneyText(amount: amount, size: 17, animatesChange: true)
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

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Money.locale
        formatter.setLocalizedDateFormatFromTemplate("LLL")
        return formatter
    }()

    fileprivate static func label(for month: Date) -> String {
        let text = monthFormatter.string(from: month).trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    /// Swift Charts строит оси на Double; сами суммы остаются Decimal и показываются через `rub`.
    fileprivate static func chartValue(_ amount: Decimal) -> Double {
        NSDecimalNumber(decimal: amount).doubleValue
    }

    private static func axisLabel(_ value: Double) -> String {
        Decimal(value).formatted(.number.notation(.compactName).locale(Money.locale))
    }
}
