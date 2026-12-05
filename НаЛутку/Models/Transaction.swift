import Foundation
import SwiftData

@Model
final class Transaction {
    @Attribute(.unique) var id: UUID
    /// Персистентная форма `amount`. В интерфейсе и расчётах используется Decimal.
    var amountStorage: String = "0"
    var date: Date
    var category: Category? = nil
    var comment: String? = nil
    var createdBy: String
    var createdAt: Date
    var updatedAt: Date

    /// Положительное значение — доход, отрицательное — расход.
    var amount: Decimal {
        get { MoneyCoding.decimal(from: amountStorage) ?? 0 }
        set {
            amountStorage = MoneyCoding.string(from: newValue)
            updatedAt = SyncClock.now()
        }
    }

    init(
        id: UUID = UUID(),
        amount: Decimal,
        date: Date,
        category: Category? = nil,
        comment: String? = nil,
        createdBy: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.amountStorage = MoneyCoding.string(from: amount)
        self.date = date
        self.category = category
        self.comment = comment
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
