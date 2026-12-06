import XCTest
@testable import Nalutku

final class SyncServiceTests: XCTestCase {
    func testJSONRoundTripUsesDecimalStrings() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let stamp = Date(timeIntervalSince1970: 1_700_000_000)
        let categoryID = UUID(uuidString: "11111111-0001-4000-8000-000000000001")!
        let snapshot = SyncSnapshot(
            schemaVersion: SyncSnapshot.currentSchemaVersion,
            updatedAt: stamp,
            settings: SettingsRecord(
                electricityTariff: dec("6.47"),
                husbandDisplayName: "Влад",
                wifeDisplayName: "Аня"
            ),
            categories: [
                CategoryRecord(
                    id: categoryID,
                    name: "Жрачка",
                    icon: "cart",
                    color: "зелёный",
                    isIncome: false,
                    createdAt: stamp,
                    updatedAt: stamp
                ),
            ],
            transactions: [
                TransactionRecord(
                    id: UUID(uuidString: "22222222-0001-4000-8000-000000000001")!,
                    amount: dec("-250.4"),
                    date: stamp,
                    categoryID: categoryID,
                    comment: "магазин",
                    createdBy: "Влад",
                    createdAt: stamp,
                    updatedAt: stamp
                ),
            ],
            salaries: [
                SalaryRecord(
                    id: UUID(uuidString: "33333333-0001-4000-8000-000000000001")!,
                    person: Person.wife.rawValue,
                    date: stamp,
                    amount: dec("100000"),
                    comment: nil,
                    createdAt: stamp,
                    updatedAt: stamp
                ),
            ],
            loans: [
                LoanRecord(
                    id: UUID(uuidString: "44444444-0001-4000-8000-000000000001")!,
                    name: "Ипотека",
                    initialAmount: dec("1000000"),
                    interestRate: dec("12"),
                    termMonths: 12,
                    monthlyPayment: dec("88848.79"),
                    startDate: stamp,
                    remainingBalance: dec("514921.06"),
                    createdAt: stamp,
                    updatedAt: stamp,
                    payments: [
                        LoanPaymentRecord(
                            id: UUID(uuidString: "55555555-0001-4000-8000-000000000001")!,
                            date: stamp,
                            amount: dec("88848.79"),
                            isPaid: false
                        ),
                    ]
                ),
            ],
            apartmentExpenses: [
                ApartmentExpenseRecord(
                    id: UUID(uuidString: "66666666-0001-4000-8000-000000000001")!,
                    type: ApartmentExpenseType.electricity.rawValue,
                    date: stamp,
                    amount: dec("326.735"),
                    previousReading: dec("100"),
                    currentReading: dec("150.5"),
                    tariff: dec("6.47"),
                    createdAt: stamp,
                    updatedAt: stamp
                ),
            ],
            savingsGoals: [
                SavingsGoalRecord(
                    id: UUID(uuidString: "77777777-0001-4000-8000-000000000001")!,
                    name: "Отпуск",
                    targetAmount: nil,
                    currentAmount: dec("5000"),
                    icon: "airplane",
                    color: "голубой",
                    createdAt: stamp,
                    updatedAt: stamp
                ),
            ]
        )

        try SyncFile.write(snapshot, to: directory)
        let fileURL = directory.appendingPathComponent(SyncFile.name)
        let raw = try Data(contentsOf: fileURL)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: raw) as? [String: Any])

        XCTAssertEqual((json["schemaVersion"] as? NSNumber)?.intValue, 1)
        let transactions = try XCTUnwrap(json["transactions"] as? [[String: Any]])
        let amountText = try XCTUnwrap(transactions[0]["amount"] as? String)
        XCTAssertFalse(amountText.contains(","))
        XCTAssertEqual(Decimal(string: amountText, locale: Locale(identifier: "en_US_POSIX")), dec("-250.4"))
        let settings = try XCTUnwrap(json["settings"] as? [String: Any])
        let tariffText = try XCTUnwrap(settings["electricityTariff"] as? String)
        XCTAssertEqual(Decimal(string: tariffText, locale: Locale(identifier: "en_US_POSIX")), dec("6.47"))
        let goals = try XCTUnwrap(json["savingsGoals"] as? [[String: Any]])
        XCTAssertTrue(goals[0]["targetAmount"] is NSNull)
        XCTAssertTrue(goals[0]["currentAmount"] is String)

        let loaded = try SyncFile.read(from: directory)
        XCTAssertEqual(loaded.schemaVersion, 1)
        XCTAssertEqual(loaded.updatedAt.timeIntervalSince1970, stamp.timeIntervalSince1970, accuracy: 0.001)
        XCTAssertEqual(loaded.transactions.first?.amount, dec("-250.4"))
        XCTAssertEqual(loaded.salaries.first?.amount, dec("100000"))
        XCTAssertEqual(loaded.salaries.first?.person, "wife")
        XCTAssertEqual(loaded.loans.first?.monthlyPayment, dec("88848.79"))
        XCTAssertEqual(loaded.loans.first?.payments.first?.amount, dec("88848.79"))
        XCTAssertEqual(loaded.apartmentExpenses.first?.amount, dec("326.735"))
        XCTAssertNil(loaded.savingsGoals.first?.targetAmount)
        XCTAssertEqual(loaded.savingsGoals.first?.currentAmount, dec("5000"))
        XCTAssertEqual(loaded.settings.husbandDisplayName, "Влад")
        XCTAssertEqual(loaded, snapshot)
    }

    private func dec(_ text: String) -> Decimal {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))!
    }
}
