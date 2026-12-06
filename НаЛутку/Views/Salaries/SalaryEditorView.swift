import SwiftUI

@MainActor
struct SalaryEditorView: View {
    @Environment(SalariesViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    let salary: Salary?

    @State private var person: Person
    @State private var date: Date
    @State private var amount: Decimal?
    @State private var comment: String

    init(salary: Salary?) {
        self.salary = salary
        _person = State(initialValue: salary?.person ?? .husband)
        _date = State(initialValue: salary?.date ?? .now)
        _amount = State(initialValue: salary?.amount)
        _comment = State(initialValue: salary?.comment ?? "")
    }

    var body: some View {
        EditorSheet(
            title: salary == nil ? "Новая зарплата" : "Изменить зарплату",
            canSave: (amount ?? 0) > 0,
            validationHint: "Введите сумму больше нуля",
            onCancel: { dismiss() },
            onSave: save
        ) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Кто получил")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                Picker("Кто получил", selection: $person) {
                    ForEach(Person.allCases, id: \.self) { item in
                        Text(vm.displayName(for: item)).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            AmountField("Сумма", value: $amount)
            GlassDateField(title: "Дата поступления", date: $date)
            GlassTextField(title: "Комментарий", text: $comment, prompt: "Аванс, премия…")
        }
    }

    private func save() {
        guard let value = amount, value > 0 else { return }
        let note = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        if let salary {
            vm.update(salary, person: person, date: date, amount: value, comment: note.isEmpty ? nil : note)
        } else {
            vm.add(person: person, date: date, amount: value, comment: note.isEmpty ? nil : note)
        }
        dismiss()
    }
}
