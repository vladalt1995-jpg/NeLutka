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

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 210, ideal: 240, max: 280)
        } detail: {
            detail
        }
        .frame(minWidth: 980, minHeight: 640)
        .tint(Theme.accent)
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(SidebarItem.allCases, selection: $selection) { item in
                Label {
                    Text(item.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                } icon: {
                    Image(systemName: item.symbol)
                        .foregroundStyle(Theme.accent)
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
        case .dashboard: DashboardView(onNavigate: { selection = $0 })
        case .transactions: TransactionsListView()
        case .salaries: SalariesListView()
        case .loans: LoansListView()
        case .apartment: ApartmentView()
        case .savings: SavingsListView()
        case .settings: SettingsView()
        }
    }
}
