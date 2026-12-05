import Foundation

/// Строковое представление Decimal для SwiftData и JSON.
/// Локаль POSIX, без группировки и без Double.
enum MoneyCoding {
    static func string(from value: Decimal) -> String {
        if value == 0 { return "0" }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 38
        formatter.decimalSeparator = "."
        formatter.minusSign = "-"
        formatter.positivePrefix = ""
        return formatter.string(from: NSDecimalNumber(decimal: value)) ?? "0"
    }

    static func decimal(from text: String) -> Decimal? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Decimal(string: trimmed, locale: Locale(identifier: "en_US_POSIX"))
    }
}

enum SyncClock {
    /// Миллисекунды, чтобы метка пережила запись в ISO-8601 без дребезга.
    static func now() -> Date {
        let milliseconds = (Date().timeIntervalSince1970 * 1000).rounded() / 1000
        return Date(timeIntervalSince1970: milliseconds)
    }
}

func normalizedComment(_ text: String?) -> String? {
    guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
        return nil
    }
    return trimmed
}
