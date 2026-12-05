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

    /// Диапазон дат пресета; nil — без ограничения.
    var range: (from: Date, to: Date)? {
        let calendar = Calendar.current
        let now = Date.now
        switch self {
        case .all:
            return nil
        case .thisMonth:
            guard let interval = calendar.dateInterval(of: .month, for: now) else { return nil }
            return (interval.start, interval.end)
        case .lastMonth:
            guard let previous = calendar.date(byAdding: .month, value: -1, to: now),
                  let interval = calendar.dateInterval(of: .month, for: previous) else { return nil }
            return (interval.start, interval.end)
        case .last30:
            guard let from = calendar.date(byAdding: .day, value: -30, to: now) else { return nil }
            return (from, now)
        }
    }
}

@MainActor
struct TransactionsListView: View {
    @Environment(TransactionsViewModel.self) private var vm

    @State private var preset: PeriodPreset = .all
    @State private var showEditor = false
    @State private var editing: Transaction?

    private struct DayGroup: Identifiable {
        let day: Date
        let items: [Transaction]
        var id: Date { day }
    }

    private var groups: [DayGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: vm.transactions) { calendar.startOfDay(for: $0.date) }
        return grouped
            .map { DayGroup(day: $0.key, items: $0.value) }
            .sorted { $0.day > $1.day }
    }

    private func openNew() {
        editing = nil
        showEditor = true
    }

    var body: some View {
        ScreenContainer(
            title: "Транзакции",
            subtitle: "Доходы и расходы по общей карте",
            trailing: {
                PrimaryButton("Добавить", systemImage: "plus") { openNew() }
            },
            content: {
                filterBar

                if vm.transactions.isEmpty {
                    EmptyStateView(
                        symbol: "list.bullet.rectangle",
                        title: "Транзакций пока нет",
                        message: hasFilters
                            ? "По выбранным фильтрам ничего не найдено."
                            : "Добавьте первую трату или поступление, и они появятся здесь.",
                        actionTitle: hasFilters ? nil : "Добавить транзакцию",
                        action: hasFilters ? nil : { openNew() }
                    )
                } else {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group.day.ruDay.capitalized(with: Money.locale))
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
    }

    private var hasFilters: Bool {
        vm.dateFrom != nil || vm.dateTo != nil || vm.categoryFilter != nil
    }

    private var filterBar: some View {
        HStack(spacing: 12) {
            Menu {
                ForEach(PeriodPreset.allCases) { item in
                    Button(item.title) {
                        preset = item
                        vm.dateFrom = item.range?.from
                        vm.dateTo = item.range?.to
                    }
                }
            } label: {
                filterLabel(symbol: "calendar", text: preset.title)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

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

            if hasFilters {
                PrimaryButton("Сбросить", systemImage: "xmark", style: .secondary) {
                    preset = .all
                    vm.dateFrom = nil
                    vm.dateTo = nil
                    vm.categoryFilter = nil
                }
            }
            Spacer()
        }
    }

    private func filterLabel(symbol: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
            Text(text)
                .foregroundStyle(Theme.textPrimary)
            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .font(.system(size: 14, weight: .medium))
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background {
            Capsule().fill(.ultraThinMaterial)
            Capsule().fill(Theme.glassTint)
        }
        .overlay { Capsule().strokeBorder(Theme.glassStroke, lineWidth: 1) }
    }

    private func row(_ transaction: Transaction) -> some View {
        let isIncome = transaction.amount > 0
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
                Text(subtitle(for: transaction))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 12)
            MoneyText(
                amount: transaction.amount,
                size: 17,
                color: isIncome ? Theme.income : Theme.textPrimary,
                signed: true
            )
            RowMenu(
                onEdit: {
                    editing = transaction
                    showEditor = true
                },
                onDelete: { vm.delete(transaction) }
            )
        }
        .glassCard(radius: Theme.smallRadius, padding: 14)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            editing = transaction
            showEditor = true
        }
    }

    private func subtitle(for transaction: Transaction) -> String {
        var parts: [String] = []
        if let comment = transaction.comment, !comment.isEmpty { parts.append(comment) }
        if !transaction.createdBy.isEmpty { parts.append(transaction.createdBy) }
        return parts.isEmpty ? " " : parts.joined(separator: " · ")
    }
}
