import XCTest
@testable import Nalutku

final class CalculationServiceTests: XCTestCase {
    func testAvailableToSpendSubtractsObligationsAndDiscretionary() {
        let available = CalculationService.availableToSpend(
            salariesReceived: dec("100000"),
            loanMonthlyPayments: dec("15000"),
            rent: dec("30000"),
            electricity: dec("1000"),
            zhku: dec("4000"),
            discretionaryExpenses: dec("12000")
        )
        XCTAssertEqual(available, dec("38000"))
    }

    func testDiscretionarySkipsObligationCategories() {
        let expenses: [(categoryName: String?, amount: Decimal)] = [
            ("Жрачка", dec("-10000")),
            ("Кредиты", dec("-15000")),
            ("Дань за коробку", dec("-30000")),
            ("ЖКУ", dec("-4000")),
            ("Алкоголь", dec("-2000")),
            ("Зарплата", dec("80000")),
        ]
        let discretionary = CalculationService.discretionaryTotal(expenses: expenses)
        XCTAssertEqual(discretionary, dec("12000"))

        let available = CalculationService.availableToSpend(
            salariesReceived: dec("100000"),
            loanMonthlyPayments: dec("15000"),
            rent: dec("30000"),
            electricity: dec("1000"),
            zhku: dec("4000"),
            discretionaryExpenses: discretionary
        )
        XCTAssertEqual(available, dec("38000"))
    }

    func testAnnuityZeroInterest() {
        let payment = CalculationService.annuityPayment(principal: dec("12000"), annualRatePercent: 0, termMonths: 12)
        XCTAssertEqual(payment, dec("1000"))
        let remaining = CalculationService.remainingBalance(
            principal: dec("12000"),
            annualRatePercent: 0,
            termMonths: 12,
            paidMonths: 5
        )
        XCTAssertEqual(remaining, dec("7000"))
    }

    func testAnnuityTwelvePercentOneYear() {
        let payment = CalculationService.annuityPayment(principal: dec("1000000"), annualRatePercent: 12, termMonths: 12)
        XCTAssertEqual(payment, dec("88848.79"))
        let halfway = CalculationService.remainingBalance(
            principal: dec("1000000"),
            annualRatePercent: 12,
            termMonths: 12,
            paidMonths: 6
        )
        XCTAssertEqual(halfway, dec("514921.06"))
        let done = CalculationService.remainingBalance(
            principal: dec("1000000"),
            annualRatePercent: 12,
            termMonths: 12,
            paidMonths: 12
        )
        XCTAssertEqual(done, dec("0"))
    }

    func testAnotherAnnuity() {
        let payment = CalculationService.annuityPayment(principal: dec("500000"), annualRatePercent: dec("9.9"), termMonths: 36)
        XCTAssertEqual(payment, dec("16110.13"))
    }

    func testElectricityAmount() {
        let amount = try? CalculationService.electricityAmount(previous: dec("100"), current: dec("150.5"), tariff: dec("6.47"))
        XCTAssertEqual(amount, dec("326.735"))
        let same = try? CalculationService.electricityAmount(previous: dec("10"), current: dec("10"), tariff: dec("5"))
        XCTAssertEqual(same, dec("0"))
    }

    func testElectricityRejectsMeterRollback() {
        XCTAssertThrowsError(
            try CalculationService.electricityAmount(previous: dec("100"), current: dec("90"), tariff: dec("5"))
        ) { error in
            XCTAssertEqual(error as? CalculationError, .currentReadingLessThanPrevious)
        }
    }

    private func dec(_ text: String) -> Decimal {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))!
    }
}
