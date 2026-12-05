import Foundation
import SwiftData

@Model
final class LoanPayment {
    @Attribute(.unique) var id: UUID
    var date: Date
    var amountStorage: String = "0"
    var isPaid: Bool
    var loan: Loan? = nil

    var amount: Decimal {
        get { MoneyText.decimal(from: amountStorage) ?? 0 }
        set { amountStorage = MoneyText.string(from: newValue) }
    }

    init(
        id: UUID = UUID(),
        date: Date,
        amount: Decimal,
        isPaid: Bool = false
    ) {
        self.id = id
        self.date = date
        self.amountStorage = MoneyText.string(from: amount)
        self.isPaid = isPaid
    }
}
