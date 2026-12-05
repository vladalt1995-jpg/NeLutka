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
        .ignoresSafeArea()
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
                shape.fill(material)
                shape.fill(Theme.glassTint)
            }
            .overlay {
                shape.strokeBorder(
                    prominent ? Theme.accent.opacity(0.6) : Theme.glassStroke,
                    lineWidth: 1
                )
            }
            .shadow(color: Theme.shadow, radius: prominent ? 28 : 16, x: 0, y: prominent ? 12 : 8)
    }
}

extension View {
    func glassCard(radius: CGFloat = Theme.cardRadius, padding: CGFloat = 22, prominent: Bool = false) -> some View {
        modifier(GlassCard(radius: radius, padding: padding, prominent: prominent))
    }
}

// MARK: - Деньги

enum Money {
    static let locale = Locale(identifier: "ru_RU")
}

extension Decimal {
    /// «1 234,50 ₽» — форматирование из Decimal, код валюты RUB.
    var rub: String {
        formatted(
            .currency(code: "RUB")
                .locale(Money.locale)
                .precision(.fractionLength(0...2))
        )
    }

    /// Со знаком «+» для положительных значений.
    var rubSigned: String {
        self > 0 ? "+\u{202F}" + rub : rub
    }

    /// Число без валюты («1 234,5»), например для показаний счётчика.
    var plain: String {
        formatted(.number.locale(Money.locale).precision(.fractionLength(0...3)))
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

    var ruDay: String {
        formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Money.locale))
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
    /// Запасное имя, если ViewModel не отдаёт отображаемое.
    var fallbackName: String {
        switch self {
        case .husband: return "Муж"
        case .wife: return "Жена"
        }
    }

    var symbol: String {
        switch self {
        case .husband: return "person.fill"
        case .wife: return "person.crop.circle.fill"
        }
    }
}
