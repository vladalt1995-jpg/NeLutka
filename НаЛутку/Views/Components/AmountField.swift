import SwiftUI

/// Поле ввода суммы на Decimal. Принимает запятую и точку, без Double.
/// Лишние символы отбрасываются на лету: только цифры и один разделитель, не больше `maxFractionDigits` знаков.
struct AmountField: View {
    let title: String
    @Binding var value: Decimal?
    var unit: String = "₽"
    var maxFractionDigits = 2

    @State private var text: String
    @FocusState private var isFocused: Bool

    private static let maxIntegerDigits = 12

    init(_ title: String, value: Binding<Decimal?>, unit: String = "₽", maxFractionDigits: Int = 2) {
        self.title = title
        self._value = value
        self.unit = unit
        self.maxFractionDigits = maxFractionDigits
        self._text = State(initialValue: Self.format(value.wrappedValue))
    }

    init(_ title: String, value: Binding<Decimal>, unit: String = "₽", maxFractionDigits: Int = 2) {
        self.init(
            title,
            value: Binding<Decimal?>(
                get: { value.wrappedValue },
                set: { value.wrappedValue = $0 ?? 0 }
            ),
            unit: unit,
            maxFractionDigits: maxFractionDigits
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)

            HStack(spacing: 8) {
                TextField("0", text: $text)
                    .textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .focused($isFocused)
                    .multilineTextAlignment(.leading)
                    .accessibilityLabel(title)

                Text(unit)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .fieldChrome(isFocused: isFocused)
        }
        .onChange(of: text) { _, newText in
            let cleaned = Self.sanitize(newText, maxFractionDigits: maxFractionDigits)
            if cleaned != newText {
                text = cleaned
                return
            }
            let parsed = Self.parse(cleaned)
            if parsed != value { value = parsed }
        }
        .onChange(of: value) { _, newValue in
            if Self.parse(text) != newValue { text = Self.format(newValue) }
        }
    }

    /// Оставляет цифры и один разделитель (запятую), обрезает лишние знаки.
    static func sanitize(_ raw: String, maxFractionDigits: Int) -> String {
        var integer = ""
        var fraction = ""
        var seenSeparator = false
        for character in raw {
            if character == "," || character == "." {
                if !seenSeparator && maxFractionDigits > 0 { seenSeparator = true }
            } else if character.isASCII, character.isNumber {
                if seenSeparator {
                    if fraction.count < maxFractionDigits { fraction.append(character) }
                } else if integer.count < maxIntegerDigits {
                    integer.append(character)
                }
            }
        }
        if seenSeparator {
            return (integer.isEmpty ? "0" : integer) + "," + fraction
        }
        return integer
    }

    static func parse(_ raw: String) -> Decimal? {
        let normalized = raw.replacingOccurrences(of: ",", with: ".")
        guard !normalized.isEmpty, normalized != "." else { return nil }
        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }

    static func format(_ value: Decimal?) -> String {
        guard let value, value != 0 else { return "" }
        return value.formatted(
            .number
                .locale(Money.locale)
                .grouping(.never)
                .precision(.fractionLength(0...3))
        )
    }
}
