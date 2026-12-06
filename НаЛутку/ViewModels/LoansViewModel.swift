import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class LoansViewModel {
    private let modelContext: ModelContext

    private(set) var loans: [Loan] = []

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
        DataBus.shared.observe { [weak self] _ in
            self?.reload()
        }
    }

    func reload() {
        let fetched = (try? modelContext.fetch(FetchDescriptor<Loan>())) ?? []
        loans = fetched.sorted { $0.startDate > $1.startDate }
    }

    func add(
        name: String,
        initialAmount: Decimal,
        interestRate: Decimal,
        termMonths: Int,
        monthlyPayment: Decimal,
        startDate: Date
    ) {
        let months = max(termMonths, 0)
        let payment = resolvedPayment(monthlyPayment, principal: initialAmount, rate: interestRate, term: months)
        let loan = Loan(
            name: trimmedName(name),
            initialAmount: initialAmount,
            interestRate: interestRate,
            termMonths: months,
            monthlyPayment: payment,
            startDate: startDate
        )
        modelContext.insert(loan)
        rebuild(loan, preservePaid: false)
        LocalStore.commit(modelContext)
    }

    func update(
        _ loan: Loan,
        name: String,
        initialAmount: Decimal,
        interestRate: Decimal,
        termMonths: Int,
        monthlyPayment: Decimal,
        startDate: Date
    ) {
        let months = max(termMonths, 0)
        loan.name = trimmedName(name)
        loan.initialAmount = initialAmount
        loan.interestRate = interestRate
        loan.termMonths = months
        loan.monthlyPayment = resolvedPayment(monthlyPayment, principal: initialAmount, rate: interestRate, term: months)
        loan.startDate = startDate
        loan.updatedAt = SyncClock.now()
        rebuild(loan, preservePaid: true)
        LocalStore.commit(modelContext)
    }

    func delete(_ loan: Loan) {
        modelContext.delete(loan)
        LocalStore.commit(modelContext)
    }

    func togglePaid(_ payment: LoanPayment) {
        payment.isPaid.toggle()
        if let loan = payment.loan {
            applyRemaining(loan)
            loan.updatedAt = SyncClock.now()
        }
        LocalStore.commit(modelContext)
    }

    func refreshSchedule(_ loan: Loan) {
        if loan.monthlyPayment <= 0 {
            loan.monthlyPayment = CalculationService.annuityPayment(
                principal: loan.initialAmount,
                annualRatePercent: loan.interestRate,
                termMonths: loan.termMonths
            )
        }
        rebuild(loan, preservePaid: true)
        loan.updatedAt = SyncClock.now()
        LocalStore.commit(modelContext)
    }

    func remainingBalance(for loan: Loan) -> Decimal {
        loan.remainingBalance
    }

    private func rebuild(_ loan: Loan, preservePaid: Bool) {
        let existing = Array(loan.payments).sorted { $0.date < $1.date }
        let previous = existing.map(\.isPaid)
        for payment in existing {
            modelContext.delete(payment)
        }
        loan.payments.removeAll()
        var created: [LoanPayment] = []
        for index in 0..<max(loan.termMonths, 0) {
            let date = Calendar.current.date(byAdding: .month, value: index, to: loan.startDate) ?? loan.startDate
            let paid = preservePaid && index < previous.count ? previous[index] : false
            let payment = LoanPayment(date: date, amount: loan.monthlyPayment, isPaid: paid)
            payment.loan = loan
            modelContext.insert(payment)
            created.append(payment)
        }
        loan.payments = created
        applyRemaining(loan)
    }

    private func applyRemaining(_ loan: Loan) {
        let paidMonths = loan.payments.filter(\.isPaid).count
        loan.remainingBalance = CalculationService.remainingBalance(
            principal: loan.initialAmount,
            annualRatePercent: loan.interestRate,
            termMonths: max(loan.termMonths, 0),
            paidMonths: paidMonths
        )
    }

    private func resolvedPayment(_ provided: Decimal, principal: Decimal, rate: Decimal, term: Int) -> Decimal {
        if provided > 0 { return provided }
        return CalculationService.annuityPayment(principal: principal, annualRatePercent: rate, termMonths: term)
    }

    private func trimmedName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Кредит" : trimmed
    }
}
