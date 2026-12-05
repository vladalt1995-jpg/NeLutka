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
        get { MoneyCoding.decimal(from: initialAmountStorage) ?? 0 }
        set { initialAmountStorage = MoneyCoding.string(from: newValue) }
    }

    var interestRate: Decimal {
        get { MoneyCoding.decimal(from: interestRateStorage) ?? 0 }
        set { interestRateStorage = MoneyCoding.string(from: newValue) }
    }

    var monthlyPayment: Decimal {
        get { MoneyCoding.decimal(from: monthlyPaymentStorage) ?? 0 }
        set { monthlyPaymentStorage = MoneyCoding.string(from: newValue) }
    }

    /// Считается аннуитетом по числу отмеченных платежей.
    var remainingBalance: Decimal {
        get { MoneyCoding.decimal(from: remainingBalanceStorage) ?? 0 }
        set { remainingBalanceStorage = MoneyCoding.string(from: newValue) }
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
        self.initialAmountStorage = MoneyCoding.string(from: initialAmount)
        self.interestRateStorage = MoneyCoding.string(from: interestRate)
        self.termMonths = termMonths
        self.monthlyPaymentStorage = MoneyCoding.string(from: monthlyPayment)
        self.startDate = startDate
        self.remainingBalanceStorage = MoneyCoding.string(from: remainingBalance ?? initialAmount)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
