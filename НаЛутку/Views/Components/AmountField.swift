import SwiftUI

/// Поле ввода суммы на Decimal. Принимает запятую и точку, без Double.
struct AmountField: View {
    let title: String
    @Binding var value: Decimal?
    var unit: String = "₽"

    @State private var text: String = ""
    @FocusState private var isFocused: Bool

    init(_ title: String, value: Binding<Decimal?>, unit: String = "₽") {
        self.title = title
        self._value = value
        self.unit = unit
    }

    init(_ title: String, value: Binding<Decimal>, unit: String = "₽") {
        self.init(
            title,
            value: Binding<Decimal?>(
                get: { value.wrappedValue },
                set: { value.wrappedValue = $0 ?? 0 }
            ),
            unit: unit
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)

            HStack(spacing: 8) {
                TextField("0", text: $text)
                    .textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .focused($isFocused)
                    .multilineTextAlignment(.leading)

                Text(unit)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.glassTint)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isFocused ? Theme.accent : Theme.glassStroke, lineWidth: isFocused ? 1.5 : 1)
            }
        }
        .onAppear { text = Self.format(value) }
        .onChange(of: text) { _, newText in
            let parsed = Self.parse(newText)
            if parsed != value { value = parsed }
        }
        .onChange(of: value) { _, newValue in
            if Self.parse(text) != newValue { text = Self.format(newValue) }
        }
    }

    static func parse(_ raw: String) -> Decimal? {
        let normalized = raw
            .replacingOccurrences(of: ",", with: ".")
            .filter { $0.isNumber || $0 == "." }
        guard !normalized.isEmpty else { return nil }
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
