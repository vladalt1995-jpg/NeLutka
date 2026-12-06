import Foundation
import SwiftData

@Model
final class Category {
    @Attribute(.unique) var id: UUID
    var name: String
    /// Имя SF Symbol.
    var icon: String
    /// HEX «#RRGGBB» или русское/английское имя цвета.
    var color: String
    var isIncome: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify, inverse: \Transaction.category)
    var transactions: [Transaction] = []

    init(
        id: UUID = UUID(),
        name: String,
        icon: String,
        color: String,
        isIncome: Bool,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
        self.isIncome = isIncome
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
