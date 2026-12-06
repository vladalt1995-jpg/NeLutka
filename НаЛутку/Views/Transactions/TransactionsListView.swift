import SwiftUI

private enum PeriodPreset: String, CaseIterable, Identifiable {
    case all, thisMonth, lastMonth, last30

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "За всё время"
        case .thisMonth: return "Этот месяц"
        case .lastMonth: return "Прошлый месяц"
        case .last30: return "30 дней"
        }
    }

    /// Диапазон дат пресета; nil — без ограничения. Верхняя граница включительная (последний день периода).
    var range: (from: Date, to: Date)? {
        let calendar = Calendar.current
        let now = Date.now
        switch self {
        case .all:
            return nil
        case .thisMonth:
            guard let interval = calendar.dateInterval(of: .month, for: now) else { return nil }
            return (interval.start, interval.end.addingTimeInterval(-1))
        case .lastMonth:
            guard let previous = calendar.date(byAdding: .month, value: -1, to: now),
                  let interval = calendar.dateInterval(of: .month, for: previous) else { return nil }
            return (interval.start, interval.end.addingTimeInterval(-1))
        case .last30:
            guard let from = calendar.date(byAdding: .day, value: -30, to: now) else { return nil }
            return (from, now)
        }
    }
}

@MainActor
struct TransactionsListView: View {
    @Environment(TransactionsViewModel.self) private var vm

    @State private var showEditor = false
    @State private var editing: Transaction?
    @State private var pendingDelete: Transaction?

    private struct DayGroup: Identifiable {
        let day: Date
        let items: [Transaction]
        var id: Date { day }
    }

    private static func groups(from transactions: [Transaction]) -> [DayGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: transactions) { calendar.startOfDay(for: $0.date) }
        return grouped
            .map { DayGroup(day: $0.key, items: $0.value) }
            .sorted { $0.day > $1.day }
    }

    private func openNew() {
        editing = nil
        showEditor = true
    }

    private func openEditor(for transaction: Transaction) {
        editing = transaction
        showEditor = true
    }

    var body: some View {
        // Фильтр и сортировка в ViewModel — вычисляемое свойство, поэтому читаем его один раз.
        let items = vm.transactions
        let groups = Self.groups(from: items)

        ScreenContainer(
            title: "Транзакции",
            subtitle: "Доходы и расходы по общей карте",
            trailing: {
                PrimaryButton("Добавить", systemImage: "plus") { openNew() }
            },
            content: {
                filterBar

                if items.isEmpty {
                    EmptyStateView(
                        symbol: "list.bullet.rectangle",
                        title: hasFilters ? "Ничего не найдено" : "Транзакций пока нет",
                        message: hasFilters
                            ? "По выбранным фильтрам транзакций нет. Попробуйте сбросить фильтры."
                            : "Добавьте первую трату или поступление, и они появятся здесь.",
                        actionTitle: hasFilters ? nil : "Добавить транзакцию",
                        action: { openNew() }
                    )
                } else {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group.day.ruDay)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)
                            ForEach(group.items, id: \.id) { transaction in
                                row(transaction)
                            }
                        }
                    }
                }
            }
        )
        .sheet(isPresented: $showEditor) {
            TransactionEditorView(transaction: editing)
        }
        .confirmDelete(
            $pendingDelete,
            title: "Удалить транзакцию?",
            message: { Self.deleteMessage(for: $0) },
            onConfirm: { vm.delete($0) }
        )
    }

    private static func deleteMessage(for transaction: Transaction) -> String {
        let name = transaction.category?.name ?? "Без категории"
        return "\(name), \(transaction.amount.rub). Это действие нельзя отменить."
    }

    private var hasFilters: Bool {
        vm.dateFrom != nil || vm.dateTo != nil || vm.categoryFilter != nil
    }

    /// Название периода берётся из фильтра ViewModel, а не из локального состояния,
    /// иначе после возврата на экран подпись расходится с реальным фильтром.
    private var periodTitle: String {
        guard vm.dateFrom != nil || vm.dateTo != nil else { return PeriodPreset.all.title }
        let calendar = Calendar.current
        for preset in PeriodPreset.allCases {
            guard let range = preset.range, let from = vm.dateFrom, let to = vm.dateTo else { continue }
            if calendar.isDate(from, inSameDayAs: range.from) && calendar.isDate(to, inSameDayAs: range.to) {
                return preset.title
            }
        }
        return "Свой период"
    }

    private var filterBar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                periodMenu
                categoryMenu
                resetButton
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 10) {
                periodMenu
                categoryMenu
                resetButton
            }
        }
    }

    private var periodMenu: some View {
        Menu {
            ForEach(PeriodPreset.allCases) { item in
                Button(item.title) {
                    vm.dateFrom = item.range?.from
                    vm.dateTo = item.range?.to
                }
            }
        } label: {
            filterLabel(symbol: "calendar", text: periodTitle)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private var categoryMenu: some View {
        Menu {
            Button("Все категории") { vm.categoryFilter = nil }
            Divider()
            ForEach(vm.categories, id: \.id) { category in
                Button(category.name, systemImage: category.icon) {
                    vm.categoryFilter = category
                }
            }
        } label: {
            filterLabel(symbol: "tag", text: vm.categoryFilter?.name ?? "Все категории")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    @ViewBuilder
    private var resetButton: some View {
        if hasFilters {
            PrimaryButton("Сбросить", systemImage: "xmark", style: .secondary) {
                vm.dateFrom = nil
                vm.dateTo = nil
                vm.categoryFilter = nil
            }
        }
    }

    private func filterLabel(symbol: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.icon)
            Text(text)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: 200, alignment: .leading)
            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .font(.system(size: 14, weight: .medium))
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(Capsule().fill(Theme.fieldFill))
        .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 1))
    }

    private func row(_ transaction: Transaction) -> some View {
        let isIncome = transaction.amount > 0
        let note = subtitle(for: transaction)
        return HStack(spacing: 14) {
            CategoryIcon(
                symbol: transaction.category?.icon ?? "questionmark",
                tint: Color(categoryColor: transaction.category?.color),
                size: 42
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.category?.name ?? "Без категории")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                if !note.isEmpty {
                    Text(note)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: 12)
            MoneyText(
                amount: transaction.amount,
                size: 17,
                color: isIncome ? Theme.income : Theme.textPrimary,
                signed: true
            )
            RowMenu(
                onEdit: { openEditor(for: transaction) },
                onDelete: { pendingDelete = transaction }
            )
        }
        .glassRow()
        .onTapGesture(count: 2) { openEditor(for: transaction) }
        .contextMenu {
            Button("Изменить", systemImage: "pencil") { openEditor(for: transaction) }
            Button("Удалить", systemImage: "trash", role: .destructive) { pendingDelete = transaction }
        }
    }

    private func subtitle(for transaction: Transaction) -> String {
        var parts: [String] = []
        if let comment = transaction.comment, !comment.isEmpty { parts.append(comment) }
        if !transaction.createdBy.isEmpty { parts.append(transaction.createdBy) }
        return parts.joined(separator: " · ")
    }
}
