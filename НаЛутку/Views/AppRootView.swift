import SwiftUI

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard
    case transactions
    case salaries
    case loans
    case apartment
    case savings
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Дашборд"
        case .transactions: return "Транзакции"
        case .salaries: return "Зарплаты"
        case .loans: return "Кредиты"
        case .apartment: return "Квартира"
        case .savings: return "На что отложили"
        case .settings: return "Настройки"
        }
    }

    var symbol: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .transactions: return "list.bullet.rectangle"
        case .salaries: return "banknote"
        case .loans: return "creditcard"
        case .apartment: return "house"
        case .savings: return "leaf"
        case .settings: return "gearshape"
        }
    }
}

/// Корневой экран macOS: боковая панель + выбранный раздел.
/// ViewModel-и ожидаются в окружении (`.environment(viewModel)`).
@MainActor
struct AppRootView: View {
    @State private var selection: SidebarItem? = .dashboard
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Переход между разделами анимируется только здесь, через транзакцию смены выбора,
    /// а не неявной анимацией на всём поддереве экрана.
    private var animatedSelection: Binding<SidebarItem?> {
        Binding(
            get: { selection },
            set: { newValue in select(newValue) }
        )
    }

    private func select(_ item: SidebarItem?) {
        guard item != selection else { return }
        if reduceMotion {
            selection = item
        } else {
            withAnimation(.easeInOut(duration: 0.22)) { selection = item }
        }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 280)
        } detail: {
            ZStack {
                AppBackground()
                detail
            }
        }
        .frame(minWidth: 820, minHeight: 600)
        .tint(Theme.accent)
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(SidebarItem.allCases, selection: animatedSelection) { item in
                Label {
                    Text(item.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                } icon: {
                    Image(systemName: item.symbol)
                        .foregroundStyle(Theme.icon)
                }
                .padding(.vertical, 4)
                .tag(item)
            }
            .scrollContentBackground(.hidden)

            SyncStatusView(compact: true)
                .padding(14)
                .glassCard(radius: Theme.smallRadius, padding: 0)
                .padding(12)
        }
        .background(AppBackground())
        .navigationTitle("НаЛутку")
    }

    @ViewBuilder
    private var detail: some View {
        switch selection ?? .dashboard {
        case .dashboard: DashboardView(onNavigate: select)
        case .transactions: TransactionsListView()
        case .salaries: SalariesListView()
        case .loans: LoansListView()
        case .apartment: ApartmentView()
        case .savings: SavingsListView()
        case .settings: SettingsView()
        }
    }
}
