import SwiftUI

/// Создание и редактирование кредита.
@MainActor
struct LoanEditorView: View {
    @Environment(LoansViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    let loan: Loan?

    @State private var name: String
    @State private var initialAmount: Decimal?
    @State private var interestRate: Decimal?
    @State private var termMonths: Int
    @State private var monthlyPayment: Decimal?
    @State private var startDate: Date

    init(loan: Loan?) {
        self.loan = loan
        _name = State(initialValue: loan?.name ?? "")
        _initialAmount = State(initialValue: loan?.initialAmount)
        _interestRate = State(initialValue: loan?.interestRate)
        _termMonths = State(initialValue: loan?.termMonths ?? 12)
        _monthlyPayment = State(initialValue: loan?.monthlyPayment)
        _startDate = State(initialValue: loan?.startDate ?? .now)
    }

    private var validationHint: String? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return "Введите название кредита" }
        if (initialAmount ?? 0) <= 0 { return "Введите сумму кредита больше нуля" }
        if (interestRate ?? 0) > 100 { return "Ставка не может быть больше 100%" }
        return nil
    }

    /// Платёж, который подставится, если оставить поле «Платёж в месяц» пустым.
    private var annuityPreview: Decimal {
        CalculationService.annuityPayment(
            principal: initialAmount ?? 0,
            annualRatePercent: interestRate ?? 0,
            termMonths: termMonths
        )
    }

    var body: some View {
        EditorSheet(
            title: loan == nil ? "Новый кредит" : "Изменить кредит",
            canSave: validationHint == nil,
            validationHint: validationHint,
            onCancel: { dismiss() },
            onSave: save
        ) {
            GlassTextField(title: "Название", text: $name, prompt: "Ипотека, потребительский…")
            AmountField("Сумма кредита", value: $initialAmount)
            ColumnsLayout(minColumnWidth: 200, spacing: 14, maxColumns: 2) {
                AmountField("Ставка", value: $interestRate, unit: "% годовых")
                AmountField("Платёж в месяц", value: $monthlyPayment)
            }
            if (monthlyPayment ?? 0) <= 0, annuityPreview > 0 {
                Text("Платёж не указан: будет рассчитан аннуитетный, \(annuityPreview.rub) в месяц.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Срок")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                Stepper(value: $termMonths, in: 1...600) {
                    Text("\(termMonths) мес.")
                        .font(.system(size: 15, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            GlassDateField(title: "Дата начала", date: $startDate)
        }
    }

    private func save() {
        guard let amount = initialAmount, amount > 0 else { return }
        let payment = monthlyPayment ?? 0
        let title = name.trimmingCharacters(in: .whitespaces)
        if let loan {
            vm.update(
                loan,
                name: title,
                initialAmount: amount,
                interestRate: interestRate ?? 0,
                termMonths: termMonths,
                monthlyPayment: payment,
                startDate: startDate
            )
        } else {
            vm.add(
                name: title,
                initialAmount: amount,
                interestRate: interestRate ?? 0,
                termMonths: termMonths,
                monthlyPayment: payment,
                startDate: startDate
            )
        }
        dismiss()
    }
}
