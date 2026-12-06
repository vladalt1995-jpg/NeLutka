import SwiftUI

@MainActor
struct LoansListView: View {
    @Environment(LoansViewModel.self) private var vm

    @State private var showEditor = false
    @State private var editing: Loan?
    @State private var selectedID: UUID?
    @State private var pendingDelete: Loan?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func openNew() {
        editing = nil
        showEditor = true
    }

    private func openEditor(for loan: Loan) {
        editing = loan
        showEditor = true
    }

    private func select(_ id: UUID?) {
        if reduceMotion {
            selectedID = id
        } else {
            withAnimation(.easeInOut(duration: 0.2)) { selectedID = id }
        }
    }

    var body: some View {
        let loans = vm.loans
        // Открытый кредит ищем по id: если его удалили (например, пришло изменение из iCloud),
        // экран вернётся к списку, а не обратится к удалённой модели.
        let selected = selectedID.flatMap { id in loans.first { $0.id == id } }

        Group {
            if let selected {
                LoanDetailView(
                    loan: selected,
                    onClose: { select(nil) },
                    onEdit: { openEditor(for: selected) }
                )
            } else {
                list(loans)
            }
        }
        .sheet(isPresented: $showEditor) {
            LoanEditorView(loan: editing)
        }
        .confirmDelete(
            $pendingDelete,
            title: "Удалить кредит?",
            message: { "«\($0.name)» и его график платежей будут удалены. Это действие нельзя отменить." },
            onConfirm: { loan in
                if selectedID == loan.id { selectedID = nil }
                vm.delete(loan)
            }
        )
    }

    private func list(_ loans: [Loan]) -> some View {
        ScreenContainer(
            title: "Кредиты",
            subtitle: "Остаток долга и график платежей",
            trailing: {
                PrimaryButton("Добавить кредит", systemImage: "plus") { openNew() }
            },
            content: {
                if loans.isEmpty {
                    EmptyStateView(
                        symbol: "creditcard",
                        title: "Кредитов нет",
                        message: "Добавьте кредит, чтобы видеть остаток, график платежей и кредитную нагрузку.",
                        actionTitle: "Добавить кредит",
                        action: { openNew() }
                    )
                } else {
                    VStack(spacing: 14) {
                        ForEach(loans, id: \.id) { loan in
                            card(loan)
                        }
                    }
                }
            }
        )
    }

    private func card(_ loan: Loan) -> some View {
        let paid = loan.initialAmount - loan.remainingBalance
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                CategoryIcon(symbol: "creditcard", size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(loan.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text("Платёж \(loan.monthlyPayment.rub) в месяц")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 3) {
                    Text("Остаток")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                    MoneyText(amount: loan.remainingBalance, size: 20, weight: .bold, color: Theme.accentStrong)
                }
                RowMenu(
                    onEdit: { openEditor(for: loan) },
                    onDelete: { pendingDelete = loan }
                )
            }
            ProgressView(value: paid.ratio(of: loan.initialAmount))
                .tint(Theme.accent)
                .accessibilityLabel("Погашено")
        }
        .glassCard()
        .contentShape(Rectangle())
        .onTapGesture { select(loan.id) }
        .contextMenu {
            Button("Открыть", systemImage: "list.bullet") { select(loan.id) }
            Button("Изменить", systemImage: "pencil") { openEditor(for: loan) }
            Button("Удалить", systemImage: "trash", role: .destructive) { pendingDelete = loan }
        }
    }
}
