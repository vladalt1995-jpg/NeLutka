import Foundation
import SwiftData

@Model
final class Loan {
    @Attribute(.unique) var id: UUID
    var name: String
    var initialAmountStorage: String = "0"
    /// Процентов годовых. 12 означает 12% в год.
    var interestRateStorage: String = "0"
    var termMonths: Int
    var monthlyPaymentStorage: String = "0"
    var startDate: Date
    var remainingBalanceStorage: String = "0"
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \LoanPayment.loan)
    var payments: [LoanPayment] = []

    var initialAmount: Decimal {
        get { MoneyText.decimal(from: initialAmountStorage) ?? 0 }
        set { initialAmountStorage = MoneyText.string(from: newValue) }
    }

    var interestRate: Decimal {
        get { MoneyText.decimal(from: interestRateStorage) ?? 0 }
        set { interestRateStorage = MoneyText.string(from: newValue) }
    }

    var monthlyPayment: Decimal {
        get { MoneyText.decimal(from: monthlyPaymentStorage) ?? 0 }
        set { monthlyPaymentStorage = MoneyText.string(from: newValue) }
    }

    /// Считается аннуитетом по числу отмеченных платежей.
    var remainingBalance: Decimal {
        get { MoneyText.decimal(from: remainingBalanceStorage) ?? 0 }
        set { remainingBalanceStorage = MoneyText.string(from: newValue) }
    }

    init(
        id: UUID = UUID(),
        name: String,
        initialAmount: Decimal,
        interestRate: Decimal,
        termMonths: Int,
        monthlyPayment: Decimal,
        startDate: Date,
        remainingBalance: Decimal? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.initialAmountStorage = MoneyText.string(from: initialAmount)
        self.interestRateStorage = MoneyText.string(from: interestRate)
        self.termMonths = termMonths
        self.monthlyPaymentStorage = MoneyText.string(from: monthlyPayment)
        self.startDate = startDate
        self.remainingBalanceStorage = MoneyText.string(from: remainingBalance ?? initialAmount)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
