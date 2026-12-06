import SwiftUI
import AppKit

// MARK: - Цвета

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    static func adaptive(light: Color, dark: Color) -> Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(isDark ? dark : light)
        }))
    }
}

enum Theme {
    // Палитра из DESIGN.md
    static let ivory = Color(hex: 0xF8F4EF)
    static let eucalyptus = Color(hex: 0x7A9E7E)
    static let eucalyptusDark = Color(hex: 0x5C7F61)
    static let eucalyptusLight = Color(hex: 0xA8C5AB)
    static let charcoal = Color(hex: 0x2C2C2C)
    static let warmGray = Color(hex: 0x6B6560)
    static let softRed = Color(hex: 0xC97B7B)

    static let deepEucalyptus = Color(hex: 0x1A2420)
    static let eucalyptusNight = Color(hex: 0x8FB392)
    static let ivoryText = Color(hex: 0xF5F0E8)

    // Семантические цвета (светлая / тёмная тема)
    static let background = Color.adaptive(light: ivory, dark: deepEucalyptus)
    static let accent = Color.adaptive(light: eucalyptus, dark: eucalyptusNight)
    /// Акцент для крупных цифр и активных состояний: достаточный контраст на стекле.
    static let accentStrong = Color.adaptive(light: eucalyptusDark, dark: eucalyptusNight)
    static let accentSoft = Color.adaptive(light: eucalyptusLight, dark: eucalyptusNight)

    static let textPrimary = Color.adaptive(light: charcoal, dark: ivoryText)
    static let textSecondary = Color.adaptive(light: warmGray, dark: Color(hex: 0xC9C3B8))

    static let income = accentStrong
    static let expense = softRed
    /// Soft Red для текста на светлом стекле слишком бледный, поэтому текст расходов чуть темнее.
    static let expenseText = Color.adaptive(light: Color(hex: 0xA14F4F), dark: Color(hex: 0xE3A0A0))

    static let buttonFill = Color.adaptive(light: eucalyptusDark, dark: eucalyptusNight)
    static let buttonText = Color.adaptive(light: Color(hex: 0xFFFFFF), dark: Color(hex: 0x14201A))

    /// Иконки на стекле: в светлой теме тёмный эвкалипт, чтобы хватало контраста.
    static let icon = accentStrong
    /// Тонкая линия для разделителей и рамок полей: белая обводка на слоновой кости не видна.
    static let hairline = Color.adaptive(light: Color(hex: 0x2C2C2C, opacity: 0.12), dark: Color.white.opacity(0.14))
    static let fieldFill = Color.adaptive(light: Color.white.opacity(0.55), dark: Color.white.opacity(0.07))
    static let rowFill = Color.adaptive(light: Color.white.opacity(0.58), dark: Color.white.opacity(0.06))
    static let rowHover = Color.adaptive(light: Color.white.opacity(0.85), dark: Color.white.opacity(0.11))

    static let glassStroke = Color.adaptive(light: Color.white.opacity(0.65), dark: Color.white.opacity(0.14))
    static let glassTint = Color.adaptive(light: Color.white.opacity(0.38), dark: Color.white.opacity(0.03))
    static let shadow = Color.adaptive(light: Color(hex: 0x3F5A44, opacity: 0.16), dark: Color.black.opacity(0.45))

    // Размеры
    static let cardRadius: CGFloat = 20
    static let heroRadius: CGFloat = 24
    static let smallRadius: CGFloat = 16
    static let spacing: CGFloat = 24
}

// MARK: - Фон

struct AppBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Theme.background
            glow
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// Размытые пятна растеризуются один раз, а не пересчитываются при прокрутке.
    private var glow: some View {
        ZStack {
            Circle()
                .fill(Theme.eucalyptusLight.opacity(scheme == .dark ? 0.10 : 0.45))
                .frame(width: 520, height: 520)
                .blur(radius: 110)
                .offset(x: -260, y: -240)
            Circle()
                .fill(Theme.eucalyptus.opacity(scheme == .dark ? 0.16 : 0.22))
                .frame(width: 460, height: 460)
                .blur(radius: 120)
                .offset(x: 320, y: 260)
        }
        .drawingGroup()
    }
}

// MARK: - Стеклянная карточка

struct GlassCard: ViewModifier {
    var radius: CGFloat = Theme.cardRadius
    var padding: CGFloat = 22
    var prominent = false

    func body(content: Content) -> some View {
        let material: Material = prominent ? .regularMaterial : .ultraThinMaterial
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .background {
                ZStack {
                    shape.fill(material)
                    shape.fill(Theme.glassTint)
                }
                .shadow(color: Theme.shadow, radius: prominent ? 24 : 14, x: 0, y: prominent ? 10 : 6)
            }
            .overlay {
                shape.strokeBorder(
                    prominent ? Theme.accent.opacity(0.6) : Theme.glassStroke,
                    lineWidth: 1
                )
            }
    }
}

/// Строка списка: без материала и размытия, чтобы длинные списки прокручивались плавно.
struct GlassRow: ViewModifier {
    var padding: CGFloat = 14
    var hoverable = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.smallRadius, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(isHovering && hoverable ? Theme.rowHover : Theme.rowFill))
            .overlay(shape.strokeBorder(Theme.hairline, lineWidth: 1))
            .contentShape(shape)
            .onHover { hovering in
                guard hoverable else { return }
                if reduceMotion {
                    isHovering = hovering
                } else {
                    withAnimation(.easeOut(duration: 0.12)) { isHovering = hovering }
                }
            }
    }
}

/// Плавное появление блока: лёгкий подъём и проявление с задержкой по порядку.
struct AppearStagger: ViewModifier {
    var index: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    func body(content: Content) -> some View {
        content
            .opacity(appeared || reduceMotion ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 14)
            .onAppear {
                guard !appeared else { return }
                if reduceMotion {
                    appeared = true
                } else {
                    withAnimation(.easeOut(duration: 0.45).delay(Double(min(index, 8)) * 0.06)) {
                        appeared = true
                    }
                }
            }
    }
}

/// Плавная смена числа (цифры «перекатываются»); при «Уменьшить движение» — без анимации.
struct SmoothChange<Value: Equatable>: ViewModifier {
    var value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .contentTransition(.numericText())
            .animation(reduceMotion ? nil : .smooth(duration: 0.4), value: value)
    }
}

extension View {
    func glassCard(radius: CGFloat = Theme.cardRadius, padding: CGFloat = 22, prominent: Bool = false) -> some View {
        modifier(GlassCard(radius: radius, padding: padding, prominent: prominent))
    }

    func glassRow(padding: CGFloat = 14, hoverable: Bool = true) -> some View {
        modifier(GlassRow(padding: padding, hoverable: hoverable))
    }

    func appearStagger(_ index: Int = 0) -> some View {
        modifier(AppearStagger(index: index))
    }

    func smoothChange<Value: Equatable>(_ value: Value) -> some View {
        modifier(SmoothChange(value: value))
    }
}

/// Раскладка колонками: сколько колонок помещается по `minColumnWidth`, столько и будет.
/// В узком окне карточки встают друг под другом. Высота строки — по самой высокой карточке.
struct ColumnsLayout: Layout {
    var minColumnWidth: CGFloat = 300
    var spacing: CGFloat = Theme.spacing
    var maxColumns = 3

    private func columns(for width: CGFloat, count: Int) -> Int {
        guard width.isFinite, width > 0 else { return min(count, maxColumns) }
        let fit = Int(((width + spacing) / (minColumnWidth + spacing)).rounded(.down))
        return max(1, min(fit, min(count, maxColumns)))
    }

    private struct Plan {
        var columns: Int
        var columnWidth: CGFloat
        var rowHeights: [CGFloat]
    }

    private func makePlan(width: CGFloat, subviews: Subviews) -> Plan {
        let count = subviews.count
        let cols = columns(for: width, count: count)
        let columnWidth = width.isFinite
            ? max(0, (width - spacing * CGFloat(cols - 1)) / CGFloat(cols))
            : minColumnWidth
        var rowHeights: [CGFloat] = []
        var index = 0
        while index < count {
            var rowHeight: CGFloat = 0
            for offset in 0..<cols where index + offset < count {
                let size = subviews[index + offset].sizeThatFits(ProposedViewSize(width: columnWidth, height: nil))
                rowHeight = max(rowHeight, size.height)
            }
            rowHeights.append(rowHeight)
            index += cols
        }
        return Plan(columns: cols, columnWidth: columnWidth, rowHeights: rowHeights)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let width = proposal.width ?? (minColumnWidth * CGFloat(min(subviews.count, maxColumns)) + spacing * CGFloat(min(subviews.count, maxColumns) - 1))
        let plan = makePlan(width: width, subviews: subviews)
        let height = plan.rowHeights.reduce(0, +) + spacing * CGFloat(max(plan.rowHeights.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let plan = makePlan(width: bounds.width, subviews: subviews)
        var y = bounds.minY
        var index = 0
        for rowHeight in plan.rowHeights {
            for offset in 0..<plan.columns where index + offset < subviews.count {
                let x = bounds.minX + CGFloat(offset) * (plan.columnWidth + spacing)
                subviews[index + offset].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: plan.columnWidth, height: rowHeight)
                )
            }
            y += rowHeight + spacing
            index += plan.columns
        }
    }
}

// MARK: - Деньги

enum Money {
    static let locale = Locale(identifier: "ru_RU")

    static let wholeStyle: Decimal.FormatStyle.Currency = .currency(code: "RUB")
        .locale(locale)
        .precision(.fractionLength(0))
    static let kopeckStyle: Decimal.FormatStyle.Currency = .currency(code: "RUB")
        .locale(locale)
        .precision(.fractionLength(2))
    static let numberStyle: Decimal.FormatStyle = .number
        .locale(locale)
        .precision(.fractionLength(0...3))
}

extension Decimal {
    /// Округлено до копеек.
    var roundedToKopecks: Decimal {
        var input = self
        var output = Decimal()
        NSDecimalRound(&output, &input, 2, .plain)
        return output
    }

    /// «1 234 ₽» или «1 234,50 ₽»: копейки показываются только если они есть. Код валюты RUB.
    var rub: String {
        let value = roundedToKopecks
        var input = value
        var whole = Decimal()
        NSDecimalRound(&whole, &input, 0, .plain)
        return value.formatted(whole == value ? Money.wholeStyle : Money.kopeckStyle)
    }

    /// Со знаком «+» для положительных значений.
    var rubSigned: String {
        roundedToKopecks > 0 ? "+\u{202F}" + rub : rub
    }

    /// Число без валюты («1 234,5»), например для показаний счётчика.
    var plain: String {
        formatted(Money.numberStyle)
    }

    /// Доля self/total для индикаторов прогресса (не деньги, поэтому Double).
    func ratio(of total: Decimal) -> Double {
        guard total > 0 else { return 0 }
        let value = NSDecimalNumber(decimal: self / total).doubleValue
        return min(max(value, 0), 1)
    }
}

// MARK: - Даты

extension Date {
    var ruShort: String {
        formatted(.dateTime.day().month(.abbreviated).year().locale(Money.locale))
    }

    /// «Воскресенье, 6 декабря»; для других лет добавляется год.
    var ruDay: String {
        let sameYear = Calendar.current.isDate(self, equalTo: Date(), toGranularity: .year)
        let text = sameYear
            ? formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Money.locale))
            : formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(Money.locale))
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    var ruMonthYear: String {
        let text = formatted(.dateTime.month(.wide).year().locale(Money.locale))
        return text.prefix(1).uppercased() + text.dropFirst()
    }
}

// MARK: - Цвета категорий

extension Color {
    /// Принимает hex («#RRGGBB») или название цвета (русское из SPEC либо английское).
    init(categoryColor raw: String?) {
        self = Color.resolveCategoryColor(raw)
    }

    private static func resolveCategoryColor(_ raw: String?) -> Color {
        let value = (raw ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        let digits = value.hasPrefix("#") ? String(value.dropFirst()) : value
        if digits.count == 6, let hex = UInt32(digits, radix: 16) {
            return Color(hex: hex)
        }

        switch value {
        case "зелёный", "зеленый", "green": return Color(hex: 0x6E9A73)
        case "оранжевый", "orange": return Color(hex: 0xD98E4A)
        case "жёлтый", "желтый", "yellow": return Color(hex: 0xD2B04C)
        case "красный", "red": return Color(hex: 0xC97B7B)
        case "синий", "blue": return Color(hex: 0x6C8FBF)
        case "коричневый", "brown": return Color(hex: 0x9A7458)
        case "фиолетовый", "purple": return Color(hex: 0x9C86BF)
        case "голубой", "cyan", "teal": return Color(hex: 0x6FB1C4)
        case "серый", "gray", "grey": return Color(hex: 0x8C8782)
        case "тёмно-красный", "темно-красный", "darkred": return Color(hex: 0x9E4F55)
        case "розовый", "pink": return Color(hex: 0xD28FA6)
        case "бежевый", "beige": return Color(hex: 0xC4AE8C)
        default: return Theme.eucalyptus
        }
    }
}

// MARK: - Люди

extension Person {
    var symbol: String {
        switch self {
        case .husband: return "person.fill"
        case .wife: return "person.crop.circle.fill"
        }
    }
}
