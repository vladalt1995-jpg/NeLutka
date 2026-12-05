import SwiftUI

@MainActor
struct LoansListView: View {
    @Environment(LoansViewModel.self) private var vm

    @State private var showEditor = false
    @State private var editing: Loan?
    @State private var selected: Loan?

    var body: some View {
        Group {
            if let selected {
                LoanDetailView(
                    loan: selected,
                    onClose: { self.selected = nil },
                    onEdit: {
                        editing = selected
                        showEditor = true
                    }
                )
            } else {
                list
            }
        }
        .sheet(isPresented: $showEditor) {
            LoanEditorView(loan: editing)
        }
    }

    private var list: some View {
        ScreenContainer(
            title: "Кредиты",
            subtitle: "Остаток долга и график платежей",
            trailing: {
                PrimaryButton("Добавить кредит", systemImage: "plus") {
                    editing = nil
                    showEditor = true
                }
            },
            content: {
                if vm.loans.isEmpty {
                    EmptyStateView(
                        symbol: "creditcard",
                        title: "Кредитов нет",
                        message: "Добавьте кредит, чтобы видеть остаток, график платежей и кредитную нагрузку.",
                        actionTitle: "Добавить кредит",
                        action: {
                            editing = nil
                            showEditor = true
                        }
                    )
                } else {
                    VStack(spacing: 14) {
                        ForEach(vm.loans, id: \.id) { loan in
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
                    Text("Платёж \(loan.monthlyPayment.rub) в месяц")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 3) {
                    Text("Остаток")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                    MoneyText(amount: loan.remainingBalance, size: 20, weight: .bold, color: Theme.accentStrong)
                }
                RowMenu(
                    onEdit: {
                        editing = loan
                        showEditor = true
                    },
                    onDelete: { vm.delete(loan) }
                )
            }
            ProgressView(value: paid.ratio(of: loan.initialAmount))
                .tint(Theme.accent)
                .accessibilityLabel("Погашено")
        }
        .glassCard()
        .contentShape(Rectangle())
        .onTapGesture { selected = loan }
    }
}
