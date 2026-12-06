import SwiftUI

/// Создание и редактирование транзакции. Знак суммы выбирается переключателем «Расход / Доход».
@MainActor
struct TransactionEditorView: View {
    @Environment(TransactionsViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    let transaction: Transaction?

    @State private var isIncome: Bool
    @State private var amount: Decimal?
    @State private var date: Date
    @State private var category: Category?
    @State private var comment: String

    init(transaction: Transaction?, startsAsIncome: Bool = false) {
        self.transaction = transaction
        if let transaction {
            _isIncome = State(initialValue: transaction.amount > 0)
            _amount = State(initialValue: abs(transaction.amount))
            _date = State(initialValue: transaction.date)
            _category = State(initialValue: transaction.category)
            _comment = State(initialValue: transaction.comment ?? "")
        } else {
            _isIncome = State(initialValue: startsAsIncome)
            _amount = State(initialValue: nil)
            _date = State(initialValue: .now)
            _category = State(initialValue: nil)
            _comment = State(initialValue: "")
        }
    }

    private var availableCategories: [Category] {
        vm.categories.filter { $0.isIncome == isIncome }
    }

    private var canSave: Bool {
        (amount ?? 0) > 0 && category != nil
    }

    private var validationHint: String? {
        if (amount ?? 0) <= 0 { return "Введите сумму больше нуля" }
        if category == nil { return "Выберите категорию" }
        return nil
    }

    var body: some View {
        EditorSheet(
            title: transaction == nil ? "Новая транзакция" : "Изменить транзакцию",
            canSave: canSave,
            validationHint: validationHint,
            onCancel: { dismiss() },
            onSave: save
        ) {
            Picker("Тип", selection: $isIncome) {
                Text("Расход").tag(false)
                Text("Доход").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: isIncome) { _, _ in
                if let current = category, current.isIncome != isIncome { category = nil }
            }

            AmountField("Сумма", value: $amount)
            GlassDateField(title: "Дата", date: $date)
            CategoryPicker(categories: availableCategories, selection: $category)
            GlassTextField(title: "Комментарий", text: $comment, prompt: "Необязательно")
        }
    }

    private func save() {
        guard let value = amount, value > 0 else { return }
        let signed = isIncome ? value : -value
        let note = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        if let transaction {
            vm.update(transaction, amount: signed, date: date, category: category, comment: note.isEmpty ? nil : note)
        } else {
            vm.add(amount: signed, date: date, category: category, comment: note.isEmpty ? nil : note)
        }
        dismiss()
    }
}
