import SwiftUI

@MainActor
struct SalariesListView: View {
    @Environment(SalariesViewModel.self) private var vm

    @State private var showEditor = false
    @State private var editing: Salary?

    private var total: Decimal {
        vm.salaries.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ScreenContainer(
            title: "Зарплаты",
            subtitle: "Поступления на общую карту",
            trailing: {
                PrimaryButton("Добавить зарплату", systemImage: "plus") {
                    editing = nil
                    showEditor = true
                }
            },
            content: {
                if vm.salaries.isEmpty {
                    EmptyStateView(
                        symbol: "banknote",
                        title: "Зарплат пока нет",
                        message: "Добавьте поступление: кто получил, когда и сколько.",
                        actionTitle: "Добавить зарплату",
                        action: {
                            editing = nil
                            showEditor = true
                        }
                    )
                } else {
                    totalCard
                    VStack(spacing: 10) {
                        ForEach(vm.salaries, id: \.id) { salary in
                            row(salary)
                        }
                    }
                }
            }
        )
        .sheet(isPresented: $showEditor) {
            SalaryEditorView(salary: editing)
        }
    }

    private var totalCard: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Всего поступлений")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                MoneyText(amount: total, size: 34, weight: .bold, color: Theme.accentStrong)
            }
            Spacer()
            Text("\(vm.salaries.count) \(Self.recordsWord(vm.salaries.count))")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
        }
        .glassCard(radius: Theme.heroRadius, padding: 24)
    }

    private func row(_ salary: Salary) -> some View {
        HStack(spacing: 14) {
            CategoryIcon(symbol: salary.person.symbol, size: 42)
            VStack(alignment: .leading, spacing: 3) {
                Text(vm.displayName(for: salary.person))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle(for: salary))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 12)
            MoneyText(amount: salary.amount, size: 17, color: Theme.income, signed: true)
            RowMenu(
                onEdit: {
                    editing = salary
                    showEditor = true
                },
                onDelete: { vm.delete(salary) }
            )
        }
        .glassCard(radius: Theme.smallRadius, padding: 14)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            editing = salary
            showEditor = true
        }
    }

    private func subtitle(for salary: Salary) -> String {
        if let comment = salary.comment, !comment.isEmpty {
            return salary.date.ruShort + " · " + comment
        }
        return salary.date.ruShort
    }

    private static func recordsWord(_ count: Int) -> String {
        let mod100 = count % 100
        let mod10 = count % 10
        if (11...14).contains(mod100) { return "записей" }
        switch mod10 {
        case 1: return "запись"
        case 2...4: return "записи"
        default: return "записей"
        }
    }
}
