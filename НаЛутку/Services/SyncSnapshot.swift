import Foundation

struct SyncSnapshot: Codable, Equatable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var updatedAt: Date
    var settings: SettingsRecord
    var categories: [CategoryRecord]
    var transactions: [TransactionRecord]
    var salaries: [SalaryRecord]
    var loans: [LoanRecord]
    var apartmentExpenses: [ApartmentExpenseRecord]
    var savingsGoals: [SavingsGoalRecord]
}

struct SettingsRecord: Equatable {
    var electricityTariff: Decimal
    var husbandDisplayName: String
    var wifeDisplayName: String
    var openingBalance: Decimal = 0
    var openingBalanceDate: Date? = nil
}

struct CategoryRecord: Codable, Equatable {
    var id: UUID
    var name: String
    var icon: String
    var color: String
    var isIncome: Bool
    var createdAt: Date
    var updatedAt: Date
}

struct TransactionRecord: Equatable {
    var id: UUID
    var amount: Decimal
    var date: Date
    var categoryID: UUID?
    var comment: String?
    var createdBy: String
    var createdAt: Date
    var updatedAt: Date
}

struct SalaryRecord: Equatable {
    var id: UUID
    var person: String
    var date: Date
    var amount: Decimal
    var comment: String?
    var createdAt: Date
    var updatedAt: Date
}

struct LoanPaymentRecord: Equatable {
    var id: UUID
    var date: Date
    var amount: Decimal
    var isPaid: Bool
}

struct LoanRecord: Equatable {
    var id: UUID
    var name: String
    var initialAmount: Decimal
    var interestRate: Decimal
    var termMonths: Int
    var monthlyPayment: Decimal
    var startDate: Date
    var remainingBalance: Decimal
    var createdAt: Date
    var updatedAt: Date
    var payments: [LoanPaymentRecord]
}

struct ApartmentExpenseRecord: Equatable {
    var id: UUID
    var type: String
    var date: Date
    var amount: Decimal
    var previousReading: Decimal?
    var currentReading: Decimal?
    var tariff: Decimal?
    var createdAt: Date
    var updatedAt: Date
}

struct SavingsGoalRecord: Equatable {
    var id: UUID
    var name: String
    var targetAmount: Decimal?
    var currentAmount: Decimal
    var icon: String?
    var color: String?
    var createdAt: Date
    var updatedAt: Date
}

enum SyncMoneyBox {
    static func encode<K: CodingKey>(_ value: Decimal, to container: inout KeyedEncodingContainer<K>, forKey key: K) throws {
        try container.encode(MoneyCoding.string(from: value), forKey: key)
    }

    static func encodeIfPresent<K: CodingKey>(_ value: Decimal?, to container: inout KeyedEncodingContainer<K>, forKey key: K) throws {
        if let value {
            try encode(value, to: &container, forKey: key)
        } else {
            try container.encodeNil(forKey: key)
        }
    }

    static func decode<K: CodingKey>(_ container: KeyedDecodingContainer<K>, forKey key: K) throws -> Decimal {
        let text = try container.decode(String.self, forKey: key)
        guard let value = MoneyCoding.decimal(from: text) else {
            throw DecodingError.dataCorruptedError(forKey: key, in: container, debugDescription: "Сумма должна быть десятичной строкой")
        }
        return value
    }

    static func decodeIfPresent<K: CodingKey>(_ container: KeyedDecodingContainer<K>, forKey key: K) throws -> Decimal? {
        guard container.contains(key) else { return nil }
        if try container.decodeNil(forKey: key) { return nil }
        return try decode(container, forKey: key)
    }
}

extension SettingsRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case electricityTariff, husbandDisplayName, wifeDisplayName, openingBalance, openingBalanceDate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        electricityTariff = try SyncMoneyBox.decode(container, forKey: .electricityTariff)
        husbandDisplayName = try container.decode(String.self, forKey: .husbandDisplayName)
        wifeDisplayName = try container.decode(String.self, forKey: .wifeDisplayName)
        openingBalance = try SyncMoneyBox.decodeIfPresent(container, forKey: .openingBalance) ?? 0
        openingBalanceDate = try container.decodeIfPresent(Date.self, forKey: .openingBalanceDate)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try SyncMoneyBox.encode(electricityTariff, to: &container, forKey: .electricityTariff)
        try container.encode(husbandDisplayName, forKey: .husbandDisplayName)
        try container.encode(wifeDisplayName, forKey: .wifeDisplayName)
        try SyncMoneyBox.encode(openingBalance, to: &container, forKey: .openingBalance)
        try container.encodeIfPresent(openingBalanceDate, forKey: .openingBalanceDate)
    }
}

extension TransactionRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, amount, date, categoryID, comment, createdBy, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        amount = try SyncMoneyBox.decode(container, forKey: .amount)
        date = try container.decode(Date.self, forKey: .date)
        categoryID = try container.decodeIfPresent(UUID.self, forKey: .categoryID)
        comment = try container.decodeIfPresent(String.self, forKey: .comment)
        createdBy = try container.decode(String.self, forKey: .createdBy)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try SyncMoneyBox.encode(amount, to: &container, forKey: .amount)
        try container.encode(date, forKey: .date)
        try container.encodeIfPresent(categoryID, forKey: .categoryID)
        try container.encodeIfPresent(comment, forKey: .comment)
        try container.encode(createdBy, forKey: .createdBy)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}

extension SalaryRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, person, date, amount, comment, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        person = try container.decode(String.self, forKey: .person)
        date = try container.decode(Date.self, forKey: .date)
        amount = try SyncMoneyBox.decode(container, forKey: .amount)
        comment = try container.decodeIfPresent(String.self, forKey: .comment)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(person, forKey: .person)
        try container.encode(date, forKey: .date)
        try SyncMoneyBox.encode(amount, to: &container, forKey: .amount)
        try container.encodeIfPresent(comment, forKey: .comment)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}

extension LoanPaymentRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, date, amount, isPaid
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        amount = try SyncMoneyBox.decode(container, forKey: .amount)
        isPaid = try container.decode(Bool.self, forKey: .isPaid)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(date, forKey: .date)
        try SyncMoneyBox.encode(amount, to: &container, forKey: .amount)
        try container.encode(isPaid, forKey: .isPaid)
    }
}

extension LoanRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, name, initialAmount, interestRate, termMonths, monthlyPayment, startDate, remainingBalance, createdAt, updatedAt, payments
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        initialAmount = try SyncMoneyBox.decode(container, forKey: .initialAmount)
        interestRate = try SyncMoneyBox.decode(container, forKey: .interestRate)
        termMonths = try container.decode(Int.self, forKey: .termMonths)
        monthlyPayment = try SyncMoneyBox.decode(container, forKey: .monthlyPayment)
        startDate = try container.decode(Date.self, forKey: .startDate)
        remainingBalance = try SyncMoneyBox.decode(container, forKey: .remainingBalance)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        payments = try container.decode([LoanPaymentRecord].self, forKey: .payments)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try SyncMoneyBox.encode(initialAmount, to: &container, forKey: .initialAmount)
        try SyncMoneyBox.encode(interestRate, to: &container, forKey: .interestRate)
        try container.encode(termMonths, forKey: .termMonths)
        try SyncMoneyBox.encode(monthlyPayment, to: &container, forKey: .monthlyPayment)
        try container.encode(startDate, forKey: .startDate)
        try SyncMoneyBox.encode(remainingBalance, to: &container, forKey: .remainingBalance)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(payments, forKey: .payments)
    }
}

extension ApartmentExpenseRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, type, date, amount, previousReading, currentReading, tariff, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        date = try container.decode(Date.self, forKey: .date)
        amount = try SyncMoneyBox.decode(container, forKey: .amount)
        previousReading = try SyncMoneyBox.decodeIfPresent(container, forKey: .previousReading)
        currentReading = try SyncMoneyBox.decodeIfPresent(container, forKey: .currentReading)
        tariff = try SyncMoneyBox.decodeIfPresent(container, forKey: .tariff)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(date, forKey: .date)
        try SyncMoneyBox.encode(amount, to: &container, forKey: .amount)
        try SyncMoneyBox.encodeIfPresent(previousReading, to: &container, forKey: .previousReading)
        try SyncMoneyBox.encodeIfPresent(currentReading, to: &container, forKey: .currentReading)
        try SyncMoneyBox.encodeIfPresent(tariff, to: &container, forKey: .tariff)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}

extension SavingsGoalRecord: Codable {
    enum CodingKeys: String, CodingKey {
        case id, name, targetAmount, currentAmount, icon, color, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        targetAmount = try SyncMoneyBox.decodeIfPresent(container, forKey: .targetAmount)
        currentAmount = try SyncMoneyBox.decode(container, forKey: .currentAmount)
        icon = try container.decodeIfPresent(String.self, forKey: .icon)
        color = try container.decodeIfPresent(String.self, forKey: .color)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try SyncMoneyBox.encodeIfPresent(targetAmount, to: &container, forKey: .targetAmount)
        try SyncMoneyBox.encode(currentAmount, to: &container, forKey: .currentAmount)
        try container.encodeIfPresent(icon, forKey: .icon)
        try container.encodeIfPresent(color, forKey: .color)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}

enum SyncFile {
    static let name = "НаЛутку.json"

    static func encode(_ snapshot: SyncSnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = SyncDates.encoding
        return try encoder.encode(snapshot)
    }

    static func decode(_ data: Data) throws -> SyncSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = SyncDates.decoding
        return try decoder.decode(SyncSnapshot.self, from: data)
    }

    static func write(_ snapshot: SyncSnapshot, to directory: URL) throws {
        let url = directory.appendingPathComponent(name, isDirectory: false)
        try encode(snapshot).write(to: url, options: .atomic)
    }

    static func read(from directory: URL) throws -> SyncSnapshot {
        let url = directory.appendingPathComponent(name, isDirectory: false)
        return try decode(try Data(contentsOf: url))
    }
}

enum SyncDates {
    static var encoding: JSONEncoder.DateEncodingStrategy {
        .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(makeFormatter().string(from: date))
        }
    }

    static var decoding: JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = makeFormatter().date(from: text) {
                return date
            }
            let fallback = ISO8601DateFormatter()
            fallback.formatOptions = [.withInternetDateTime]
            fallback.timeZone = TimeZone(secondsFromGMT: 0)
            if let date = fallback.date(from: text) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Некорректная дата")
        }
    }

    private static func makeFormatter() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }
}
