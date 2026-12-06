import SwiftUI

private enum SavingsOperation: Identifiable {
    case deposit(SavingsGoal)
    case withdraw(SavingsGoal)

    var id: String {
        switch self {
        case .deposit(let goal): return "deposit-\(goal.id)"
        case .withdraw(let goal): return "withdraw-\(goal.id)"
        }
    }
}

@MainActor
struct SavingsListView: View {
    @Environment(SavingsViewModel.self) private var vm

    @State private var showEditor = false
    @State private var editing: SavingsGoal?
    @State private var operation: SavingsOperation?
    @State private var pendingDelete: SavingsGoal?

    private func openNew() {
        editing = nil
        showEditor = true
    }

    private func openEditor(for goal: SavingsGoal) {
        editing = goal
        showEditor = true
    }

    var body: some View {
        let goals = vm.goals
        let total = goals.reduce(Decimal(0)) { $0 + $1.currentAmount }

        ScreenContainer(
            title: "На что отложили",
            subtitle: "Копилки на отпуск, технику и подушку",
            trailing: {
                PrimaryButton("Новая копилка", systemImage: "plus") { openNew() }
            },
            content: {
                if goals.isEmpty {
                    EmptyStateView(
                        symbol: "leaf",
                        title: "Копилок пока нет",
                        message: "Создайте копилку, например «Отпуск» или «Подушка», и пополняйте её.",
                        actionTitle: "Создать копилку",
                        action: { openNew() }
                    )
                } else {
                    totalCard(total: total)
                        .appearStagger(0)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: Theme.spacing, alignment: .top)], spacing: Theme.spacing) {
                        ForEach(goals, id: \.id) { goal in
                            card(goal)
                        }
                    }
                }
            }
        )
        .sheet(isPresented: $showEditor) {
            SavingsGoalEditorView(goal: editing)
        }
        .sheet(item: $operation) { item in
            switch item {
            case .deposit(let goal): SavingsAmountSheet(goal: goal, isDeposit: true)
            case .withdraw(let goal): SavingsAmountSheet(goal: goal, isDeposit: false)
            }
        }
        .confirmDelete(
            $pendingDelete,
            title: "Удалить копилку?",
            message: { "«\($0.name)» с накопленными \($0.currentAmount.rub) будет удалена. Это действие нельзя отменить." },
            onConfirm: { vm.delete($0) }
        )
    }

    private func totalCard(total: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Всего отложено")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            MoneyText(amount: total, size: 40, weight: .bold, color: Theme.accentStrong, animatesChange: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: Theme.heroRadius, padding: 24, prominent: true)
    }

    private func card(_ goal: SavingsGoal) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                CategoryIcon(
                    symbol: goal.icon ?? "leaf",
                    tint: goal.color == nil ? Theme.accentStrong : Color(categoryColor: goal.color),
                    size: 42
                )
                Text(goal.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                Spacer(minLength: 8)
                RowMenu(
                    onEdit: { openEditor(for: goal) },
                    onDelete: { pendingDelete = goal }
                )
            }

            MoneyText(amount: goal.currentAmount, size: 28, weight: .bold, animatesChange: true)

            if let target = goal.targetAmount, target > 0 {
                ProgressView(value: goal.currentAmount.ratio(of: target))
                    .tint(Theme.accent)
                    .accessibilityLabel("Прогресс к цели")
                Text("из \(target.rub)")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                Text("Без цели")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
            }

            HStack(spacing: 10) {
                PrimaryButton("Пополнить", systemImage: "plus") { operation = .deposit(goal) }
                PrimaryButton("Списать", systemImage: "minus", style: .secondary) { operation = .withdraw(goal) }
                    .disabled(goal.currentAmount <= 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}

/// Пополнение или списание суммы с копилки.
@MainActor
struct SavingsAmountSheet: View {
    @Environment(SavingsViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    let goal: SavingsGoal
    let isDeposit: Bool

    @State private var amount: Decimal?

    private var exceeds: Bool {
        !isDeposit && (amount ?? 0) > goal.currentAmount
    }

    var body: some View {
        EditorSheet(
            title: isDeposit ? "Пополнить «\(goal.name)»" : "Списать с «\(goal.name)»",
            saveTitle: isDeposit ? "Пополнить" : "Списать",
            canSave: (amount ?? 0) > 0 && !exceeds,
            validationHint: exceeds ? "Нельзя списать больше, чем отложено" : "Введите сумму больше нуля",
            onCancel: { dismiss() },
            onSave: save
        ) {
            Text("Сейчас отложено: \(goal.currentAmount.rub)")
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
            AmountField("Сумма", value: $amount)
            if exceeds {
                Label("Нельзя списать больше, чем отложено.", systemImage: "exclamationmark.triangle")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.expenseText)
            }
        }
    }

    private func save() {
        guard let value = amount, value > 0 else { return }
        if isDeposit {
            vm.deposit(goal, amount: value)
        } else {
            vm.withdraw(goal, amount: value)
        }
        dismiss()
    }
}
