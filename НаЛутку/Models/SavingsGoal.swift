import Foundation
import SwiftData

@Model
final class SavingsGoal {
    @Attribute(.unique) var id: UUID
    var name: String
    var targetAmountStorage: String?
    var currentAmountStorage: String = "0"
    var icon: String?
    var color: String?
    var createdAt: Date
    var updatedAt: Date

    var targetAmount: Decimal? {
        get { targetAmountStorage.flatMap(MoneyCoding.decimal(from:)) }
        set {
            targetAmountStorage = newValue.map(MoneyCoding.string(from:))
            updatedAt = SyncClock.now()
        }
    }

    var currentAmount: Decimal {
        get { MoneyCoding.decimal(from: currentAmountStorage) ?? 0 }
        set {
            currentAmountStorage = MoneyCoding.string(from: newValue)
            updatedAt = SyncClock.now()
        }
    }

    init(
        id: UUID = UUID(),
        name: String,
        targetAmount: Decimal? = nil,
        currentAmount: Decimal = 0,
        icon: String? = nil,
        color: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.targetAmountStorage = targetAmount.map(MoneyCoding.string(from:))
        self.currentAmountStorage = MoneyCoding.string(from: currentAmount)
        self.icon = icon
        self.color = color
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
