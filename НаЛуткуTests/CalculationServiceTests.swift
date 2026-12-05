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

    func testAccountBalanceMovesAfterOpeningDate() {
        let opening = day(2026, 12, 1)
        let withMovements = CalculationService.accountBalance(
            openingBalance: dec("50000"),
            openingDate: opening,
            transactions: [
                (day(2026, 12, 1), dec("99999"), "Прочие доходы"),
                (day(2026, 12, 2), dec("10000"), "Прочие доходы"),
                (day(2026, 12, 3), dec("-3000"), "Жрачка"),
            ],
            salaries: [],
            calendar: utc
        )
        XCTAssertEqual(withMovements, dec("57000"))

        let afterDelete = CalculationService.accountBalance(
            openingBalance: dec("50000"),
            openingDate: opening,
            transactions: [
                (day(2026, 12, 2), dec("10000"), "Прочие доходы"),
            ],
            salaries: [],
            calendar: utc
        )
        XCTAssertEqual(afterDelete, dec("60000"))
    }

    func testAccountBalanceAddsSalaryUnlessDuplicated() {
        let opening = day(2026, 12, 1)
        let onlySalary = CalculationService.accountBalance(
            openingBalance: dec("1000"),
            openingDate: opening,
            transactions: [],
            salaries: [(day(2026, 12, 5), dec("80000"))],
            calendar: utc
        )
        XCTAssertEqual(onlySalary, dec("81000"))

        let duplicated = CalculationService.accountBalance(
            openingBalance: dec("1000"),
            openingDate: opening,
            transactions: [(day(2026, 12, 5), dec("80000"), "Зарплата")],
            salaries: [(day(2026, 12, 5), dec("80000"))],
            calendar: utc
        )
        XCTAssertEqual(duplicated, dec("81000"))

        let otherIncomeSameDay = CalculationService.accountBalance(
            openingBalance: 0,
            openingDate: opening,
            transactions: [(day(2026, 12, 5), dec("80000"), "Прочие доходы")],
            salaries: [(day(2026, 12, 5), dec("80000"))],
            calendar: utc
        )
        XCTAssertEqual(otherIncomeSameDay, dec("160000"))
    }

    func testAccountBalanceIgnoresSalaryBeforeOpeningDate() {
        let balance = CalculationService.accountBalance(
            openingBalance: dec("1000"),
            openingDate: day(2026, 12, 10),
            transactions: [(day(2026, 12, 11), dec("-200"), "Жрачка")],
            salaries: [(day(2026, 12, 1), dec("5000"))],
            calendar: utc
        )
        XCTAssertEqual(balance, dec("800"))
    }

    func testAccountBalanceDoesNotReplaceAvailableToSpend() {
        let available = CalculationService.availableToSpend(
            salariesReceived: dec("100000"),
            loanMonthlyPayments: dec("15000"),
            rent: dec("30000"),
            electricity: dec("1000"),
            zhku: dec("4000"),
            discretionaryExpenses: dec("12000")
        )
        let onCard = CalculationService.accountBalance(
            openingBalance: dec("50000"),
            openingDate: day(2026, 12, 1),
            transactions: [(day(2026, 12, 2), dec("-1000"), "Жрачка")],
            salaries: [(day(2026, 12, 2), dec("100000"))],
            calendar: utc
        )
        XCTAssertEqual(available, dec("38000"))
        XCTAssertEqual(onCard, dec("149000"))
    }

    func testElectricityRejectsMeterRollback() {
        XCTAssertThrowsError(
            try CalculationService.electricityAmount(previous: dec("100"), current: dec("90"), tariff: dec("5"))
        ) { error in
            XCTAssertEqual(error as? CalculationError, .currentReadingLessThanPrevious)
        }
    }

    func testMonthlyFlowsSplitIncomeAndExpensesByMonth() {
        let flows = DashboardViewModel.monthlyFlows(
            transactions: [
                (day(2026, 12, 3), dec("-1500"), "Жрачка"),
                (day(2026, 12, 4), dec("500"), "Прочие доходы"),
                (day(2026, 11, 20), dec("-700"), "Аптека"),
                (day(2026, 5, 1), dec("-999"), "Жрачка"),
            ],
            salaries: [],
            months: 3,
            now: day(2026, 12, 15),
            calendar: utc
        )
        XCTAssertEqual(flows.count, 3)
        XCTAssertEqual(flows.map(\.expenses), [dec("0"), dec("700"), dec("1500")])
        XCTAssertEqual(flows.map(\.income), [dec("0"), dec("0"), dec("500")])
        XCTAssertEqual(flows.last?.net, dec("-1000"))
    }

    func testMonthlyFlowsCountSalaryThatExistsOnlyAsTransaction() {
        let flows = DashboardViewModel.monthlyFlows(
            transactions: [(day(2026, 12, 2), dec("100000"), "Зарплата")],
            salaries: [],
            months: 1,
            now: day(2026, 12, 20),
            calendar: utc
        )
        XCTAssertEqual(flows.count, 1)
        XCTAssertEqual(flows.first?.income, dec("100000"))
        XCTAssertEqual(flows.first?.expenses, dec("0"))
    }

    func testMonthlyFlowsDoNotDoubleCountSalaryTransaction() {
        let flows = DashboardViewModel.monthlyFlows(
            transactions: [(day(2026, 12, 2), dec("100000"), "Зарплата")],
            salaries: [
                (day(2026, 12, 2), dec("100000")),
                (day(2026, 12, 16), dec("20000")),
            ],
            months: 1,
            now: day(2026, 12, 20),
            calendar: utc
        )
        XCTAssertEqual(flows.first?.income, dec("120000"))
    }

    private func dec(_ text: String) -> Decimal {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))!
    }

    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        utc.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
}
