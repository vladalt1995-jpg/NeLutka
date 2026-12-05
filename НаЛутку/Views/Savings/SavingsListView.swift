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

    private var total: Decimal {
        vm.goals.reduce(0) { $0 + $1.currentAmount }
    }

    var body: some View {
        ScreenContainer(
            title: "На что отложили",
            subtitle: "Копилки на отпуск, технику и подушку",
            trailing: {
                PrimaryButton("Новая копилка", systemImage: "plus") {
                    editing = nil
                    showEditor = true
                }
            },
            content: {
                if vm.goals.isEmpty {
                    EmptyStateView(
                        symbol: "leaf",
                        title: "Копилок пока нет",
                        message: "Создайте копилку, например «Отпуск» или «Подушка», и пополняйте её.",
                        actionTitle: "Создать копилку",
                        action: {
                            editing = nil
                            showEditor = true
                        }
                    )
                } else {
                    totalCard
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: Theme.spacing, alignment: .top)], spacing: Theme.spacing) {
                        ForEach(vm.goals, id: \.id) { goal in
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
    }

    private var totalCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Всего отложено")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            MoneyText(amount: total, size: 40, weight: .bold, color: Theme.accentStrong)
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
                    onEdit: {
                        editing = goal
                        showEditor = true
                    },
                    onDelete: { vm.delete(goal) }
                )
            }

            MoneyText(amount: goal.currentAmount, size: 28, weight: .bold)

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
