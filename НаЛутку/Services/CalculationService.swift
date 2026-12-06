import Foundation

enum CalculationError: Error, Equatable {
    /// Текущие показания меньше предыдущих. Сумму в этом случае не выдумываем.
    case currentReadingLessThanPrevious
}

enum CalculationService {
    /// Эти категории уже входят в обязательства (кредит, ЖКУ, аренда «коробки»).
    /// Их нельзя ещё раз передавать внутри произвольных расходов.
    static let obligationCategoryNames: Set<String> = ["Кредиты", "ЖКУ", "Дань за коробку"]
    /// Транзакция этой категории — та же зарплата, что лежит в Salary. Второй раз в остаток её не кладём.
    static let salaryCategoryName = "Зарплата"

    /// Зарплаты месяца минус обязательства минус уже потраченные произвольные расходы.
    /// `discretionaryExpenses` — положительная сумма расходов без категорий обязательств.
    static func availableToSpend(
        salariesReceived: Decimal,
        loanMonthlyPayments: Decimal,
        rent: Decimal,
        electricity: Decimal,
        zhku: Decimal,
        discretionaryExpenses: Decimal
    ) -> Decimal {
        let obligations = loanMonthlyPayments + rent + electricity + zhku
        return salariesReceived - obligations - discretionaryExpenses
    }

    /// Складывает модули расходных сумм (amount < 0) и пропускает категории обязательств.
    static func discretionaryTotal(expenses: [(categoryName: String?, amount: Decimal)]) -> Decimal {
        var total = Decimal(0)
        for item in expenses {
            guard item.amount < 0 else { continue }
            if let name = item.categoryName, obligationCategoryNames.contains(name) {
                continue
            }
            total += -item.amount
        }
        return total
    }

    /// Аннуитетный платёж. `annualRatePercent` — процентов годовых (12 = 12%).
    static func annuityPayment(principal: Decimal, annualRatePercent: Decimal, termMonths: Int) -> Decimal {
        guard termMonths > 0, principal > 0 else { return 0 }
        let rate = annualRatePercent > 0 ? annualRatePercent : 0
        if rate == 0 {
            return roundMoney(principal / Decimal(termMonths))
        }
        let monthlyRate = rate / Decimal(100) / Decimal(12)
        let factor = pow(Decimal(1) + monthlyRate, termMonths)
        let payment = principal * monthlyRate * factor / (factor - 1)
        return roundMoney(payment)
    }

    /// Остаток основного долга после `paidMonths` аннуитетных платежей.
    static func remainingBalance(
        principal: Decimal,
        annualRatePercent: Decimal,
        termMonths: Int,
        paidMonths: Int
    ) -> Decimal {
        guard principal > 0 else { return 0 }
        guard termMonths > 0 else { return roundMoney(principal) }
        if paidMonths >= termMonths { return 0 }
        if paidMonths <= 0 { return roundMoney(principal) }
        let rate = annualRatePercent > 0 ? annualRatePercent : 0
        if rate == 0 {
            return roundMoney(principal * Decimal(termMonths - paidMonths) / Decimal(termMonths))
        }
        let monthlyRate = rate / Decimal(100) / Decimal(12)
        let factorN = pow(Decimal(1) + monthlyRate, termMonths)
        let factorK = pow(Decimal(1) + monthlyRate, paidMonths)
        let balance = principal * (factorN - factorK) / (factorN - 1)
        return roundMoney(balance)
    }

/// Остаток на карте. Это не «Можно потратить» и не график.
    /// Заданный остаток плюс транзакции со знаком строго после календарного дня `openingDate`
    /// и не позже сегодня. Записи Salary сюда не входят: поступление на карту вносят транзакцией.
    static func accountBalance(
        openingBalance: Decimal,
        openingDate: Date?,
        transactions: [(date: Date, amount: Decimal)],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Decimal {
        guard let openingDate else { return openingBalance }
        let openingDay = calendar.startOfDay(for: openingDate)
        let today = calendar.startOfDay(for: now)
        var balance = openingBalance
        for transaction in transactions {
            let day = calendar.startOfDay(for: transaction.date)
            guard day > openingDay, day <= today else { continue }
            balance += transaction.amount
        }
        return balance
    }

    /// (текущие − предыдущие) × тариф. Если счётчик отмотали назад — ошибка, не ноль «наугад».
    static func electricityAmount(previous: Decimal, current: Decimal, tariff: Decimal) throws -> Decimal {
        if current < previous {
            throw CalculationError.currentReadingLessThanPrevious
        }
        return (current - previous) * tariff
    }

    static func roundMoney(_ value: Decimal) -> Decimal {
        var input = value
        var output = Decimal()
        NSDecimalRound(&output, &input, 2, .plain)
        return output
    }

    private static func pow(_ base: Decimal, _ exponent: Int) -> Decimal {
        if exponent <= 0 { return exponent == 0 ? 1 : 0 }
        var result = Decimal(1)
        var factor = base
        var remaining = exponent
        while remaining > 0 {
            if remaining & 1 == 1 {
                result *= factor
            }
            remaining >>= 1
            if remaining > 0 {
                factor *= factor
            }
        }
        return result
    }
}

enum MonthWindow {
    static func interval(containing date: Date, calendar: Calendar = .current) -> DateInterval {
        let components = calendar.dateComponents([.year, .month], from: date)
        let start = calendar.date(from: components) ?? date
        let end = calendar.date(byAdding: .month, value: 1, to: start) ?? start
        return DateInterval(start: start, end: end)
    }

    static func contains(_ date: Date, _ interval: DateInterval) -> Bool {
        date >= interval.start && date < interval.end
    }
}
