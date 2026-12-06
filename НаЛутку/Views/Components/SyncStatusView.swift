import SwiftUI

/// Индикатор состояния синхронизации через iCloud Drive.
@MainActor
struct SyncStatusView: View {
    @Environment(SyncViewModel.self) private var sync
    var compact = false

    var body: some View {
        HStack(spacing: 10) {
            statusIcon
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: compact ? 12 : 14, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let detail {
                    Text(detail)
                        .font(.system(size: compact ? 11 : 12))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch sync.status {
        case .syncing:
            ProgressView()
                .controlSize(.small)
                .frame(width: 22, height: 22)
        default:
            Image(systemName: symbol)
                .font(.system(size: compact ? 15 : 18, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 22, height: 22)
        }
    }

    private var symbol: String {
        switch sync.status {
        case .notConfigured: return "icloud.slash"
        case .idle: return "icloud"
        case .syncing: return "arrow.triangle.2.circlepath.icloud"
        case .synced: return "checkmark.icloud"
        case .error: return "exclamationmark.icloud"
        }
    }

    private var tint: Color {
        switch sync.status {
        case .error: return Theme.expenseText
        case .notConfigured: return Theme.textSecondary
        default: return Theme.accentStrong
        }
    }

    private var title: String {
        switch sync.status {
        case .notConfigured: return "Папка не выбрана"
        case .idle: return "iCloud Drive"
        case .syncing: return "Синхронизация…"
        case .synced: return "Синхронизировано"
        case .error: return "Ошибка синхронизации"
        }
    }

    private var detail: String? {
        switch sync.status {
        case .error(let message):
            return message
        case .notConfigured:
            return "Выберите общую папку в настройках"
        default:
            if let date = sync.lastSyncDate {
                return "Обновлено " + date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(Money.locale))
            }
            return sync.folderName
        }
    }
}
