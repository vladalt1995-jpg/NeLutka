import SwiftUI

/// Создание и редактирование копилки «На что отложили».
@MainActor
struct SavingsGoalEditorView: View {
    @Environment(SavingsViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    let goal: SavingsGoal?

    @State private var name: String
    @State private var target: Decimal?
    @State private var icon: String

    private static let icons = [
        "leaf", "airplane", "laptopcomputer", "shield", "pawprint", "house",
        "car", "gift", "graduationcap", "cross.case", "gamecontroller", "star"
    ]

    init(goal: SavingsGoal?) {
        self.goal = goal
        _name = State(initialValue: goal?.name ?? "")
        _target = State(initialValue: goal?.targetAmount)
        _icon = State(initialValue: goal?.icon ?? "leaf")
    }

    var body: some View {
        EditorSheet(
            title: goal == nil ? "Новая копилка" : "Изменить копилку",
            canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty,
            validationHint: "Введите название копилки",
            onCancel: { dismiss() },
            onSave: save
        ) {
            GlassTextField(title: "Название", text: $name, prompt: "Отпуск, Новый Mac, Подушка…")
            AmountField("Цель (необязательно)", value: $target)

            VStack(alignment: .leading, spacing: 8) {
                Text("Иконка")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 8)], spacing: 8) {
                    ForEach(Self.icons, id: \.self) { symbol in
                        Button {
                            icon = symbol
                        } label: {
                            CategoryIcon(symbol: symbol, size: 44)
                                .overlay {
                                    Circle().strokeBorder(Theme.accentStrong, lineWidth: icon == symbol ? 2 : 0)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(symbol)
                        .accessibilityAddTraits(icon == symbol ? .isSelected : [])
                    }
                }
            }
        }
    }

    private func save() {
        let title = name.trimmingCharacters(in: .whitespaces)
        let goalTarget = (target ?? 0) > 0 ? target : nil
        if let goal {
            vm.update(goal, name: title, targetAmount: goalTarget, icon: icon, color: goal.color)
        } else {
            vm.add(name: title, targetAmount: goalTarget, icon: icon, color: nil)
        }
        dismiss()
    }
}
