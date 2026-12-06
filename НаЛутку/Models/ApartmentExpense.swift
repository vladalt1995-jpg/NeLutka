import Foundation
import SwiftData

enum ApartmentExpenseType: String, Codable, CaseIterable, Identifiable {
    case rent
    case electricity
    case zhku

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rent: "Аренда"
        case .electricity: "Электричество"
        case .zhku: "ЖКУ"
        }
    }
}

@Model
final class ApartmentExpense {
    @Attribute(.unique) var id: UUID
    var typeStorage: String = ApartmentExpenseType.rent.rawValue
    var date: Date
    var amountStorage: String = "0"
    var previousReadingStorage: String?
    var currentReadingStorage: String?
    var tariffStorage: String?
    var createdAt: Date
    var updatedAt: Date

    var type: ApartmentExpenseType {
        get { ApartmentExpenseType(rawValue: typeStorage) ?? .rent }
        set { typeStorage = newValue.rawValue }
    }

    var amount: Decimal {
        get { MoneyCoding.decimal(from: amountStorage) ?? 0 }
        set { amountStorage = MoneyCoding.string(from: newValue) }
    }

    var previousReading: Decimal? {
        get { previousReadingStorage.flatMap(MoneyCoding.decimal(from:)) }
        set { previousReadingStorage = newValue.map(MoneyCoding.string(from:)) }
    }

    var currentReading: Decimal? {
        get { currentReadingStorage.flatMap(MoneyCoding.decimal(from:)) }
        set { currentReadingStorage = newValue.map(MoneyCoding.string(from:)) }
    }

    var tariff: Decimal? {
        get { tariffStorage.flatMap(MoneyCoding.decimal(from:)) }
        set { tariffStorage = newValue.map(MoneyCoding.string(from:)) }
    }

    init(
        id: UUID = UUID(),
        type: ApartmentExpenseType,
        date: Date,
        amount: Decimal,
        previousReading: Decimal? = nil,
        currentReading: Decimal? = nil,
        tariff: Decimal? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.typeStorage = type.rawValue
        self.date = date
        self.amountStorage = MoneyCoding.string(from: amount)
        self.previousReadingStorage = previousReading.map(MoneyCoding.string(from:))
        self.currentReadingStorage = currentReading.map(MoneyCoding.string(from:))
        self.tariffStorage = tariff.map(MoneyCoding.string(from:))
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
