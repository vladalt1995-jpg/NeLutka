import Foundation
import SwiftData

enum Person: String, Codable, CaseIterable, Identifiable {
    case husband
    case wife

    var id: String { rawValue }

    var fallbackName: String {
        switch self {
        case .husband: "Муж"
        case .wife: "Жена"
        }
    }
}

@Model
final class Salary {
    @Attribute(.unique) var id: UUID
    var personStorage: String = Person.husband.rawValue
    var date: Date
    var amountStorage: String = "0"
    var comment: String? = nil
    var createdAt: Date
    var updatedAt: Date

    var person: Person {
        get { Person(rawValue: personStorage) ?? .husband }
        set {
            personStorage = newValue.rawValue
            updatedAt = SyncClock.now()
        }
    }

    var amount: Decimal {
        get { MoneyCoding.decimal(from: amountStorage) ?? 0 }
        set {
            amountStorage = MoneyCoding.string(from: newValue)
            updatedAt = SyncClock.now()
        }
    }

    init(
        id: UUID = UUID(),
        person: Person,
        date: Date,
        amount: Decimal,
        comment: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.personStorage = person.rawValue
        self.date = date
        self.amountStorage = MoneyCoding.string(from: amount)
        self.comment = comment
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
