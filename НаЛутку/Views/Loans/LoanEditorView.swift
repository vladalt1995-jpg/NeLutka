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

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && (initialAmount ?? 0) > 0
            && (monthlyPayment ?? 0) > 0
            && termMonths > 0
    }

    var body: some View {
        EditorSheet(
            title: loan == nil ? "Новый кредит" : "Изменить кредит",
            canSave: canSave,
            onCancel: { dismiss() },
            onSave: save
        ) {
            GlassTextField(title: "Название", text: $name, prompt: "Ипотека, потребительский…")
            AmountField("Сумма кредита", value: $initialAmount)
            HStack(alignment: .top, spacing: 14) {
                AmountField("Ставка", value: $interestRate, unit: "% годовых")
                AmountField("Платёж в месяц", value: $monthlyPayment)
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
        guard let amount = initialAmount, let payment = monthlyPayment else { return }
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
