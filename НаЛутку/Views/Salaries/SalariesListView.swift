import SwiftUI

@MainActor
struct SalariesListView: View {
    @Environment(SalariesViewModel.self) private var vm

    @State private var showEditor = false
    @State private var editing: Salary?
    @State private var pendingDelete: Salary?

    private func openNew() {
        editing = nil
        showEditor = true
    }

    private func openEditor(for salary: Salary) {
        editing = salary
        showEditor = true
    }

    var body: some View {
        // displayName(for:) обращается к хранилищу, поэтому имена берём один раз, а не в каждой строке.
        let salaries = vm.salaries
        let names = Dictionary(uniqueKeysWithValues: Person.allCases.map { ($0, vm.displayName(for: $0)) })
        let total = salaries.reduce(Decimal(0)) { $0 + $1.amount }

        ScreenContainer(
            title: "Зарплаты",
            subtitle: "Поступления на общую карту",
            trailing: {
                PrimaryButton("Добавить зарплату", systemImage: "plus") { openNew() }
            },
            content: {
                if salaries.isEmpty {
                    EmptyStateView(
                        symbol: "banknote",
                        title: "Зарплат пока нет",
                        message: "Добавьте поступление: кто получил, когда и сколько.",
                        actionTitle: "Добавить зарплату",
                        action: { openNew() }
                    )
                } else {
                    totalCard(total: total, count: salaries.count)
                        .appearStagger(0)
                    VStack(spacing: 10) {
                        ForEach(salaries, id: \.id) { salary in
                            row(salary, name: names[salary.person] ?? salary.person.fallbackName)
                        }
                    }
                }
            }
        )
        .sheet(isPresented: $showEditor) {
            SalaryEditorView(salary: editing)
        }
        .confirmDelete(
            $pendingDelete,
            title: "Удалить зарплату?",
            message: { "Поступление на \($0.amount.rub) будет удалено. Это действие нельзя отменить." },
            onConfirm: { vm.delete($0) }
        )
    }

    private func totalCard(total: Decimal, count: Int) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Всего поступлений")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                MoneyText(amount: total, size: 34, weight: .bold, color: Theme.accentStrong, animatesChange: true)
            }
            Spacer(minLength: 12)
            Text("\(count) \(Self.recordsWord(count))")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
        }
        .glassCard(radius: Theme.heroRadius, padding: 24)
    }

    private func row(_ salary: Salary, name: String) -> some View {
        HStack(spacing: 14) {
            CategoryIcon(symbol: salary.person.symbol, size: 42)
            VStack(alignment: .leading, spacing: 3) {
                Text(name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(subtitle(for: salary))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 12)
            MoneyText(amount: salary.amount, size: 17, color: Theme.income, signed: true)
            RowMenu(
                onEdit: { openEditor(for: salary) },
                onDelete: { pendingDelete = salary }
            )
        }
        .glassRow()
        .onTapGesture(count: 2) { openEditor(for: salary) }
        .contextMenu {
            Button("Изменить", systemImage: "pencil") { openEditor(for: salary) }
            Button("Удалить", systemImage: "trash", role: .destructive) { pendingDelete = salary }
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
