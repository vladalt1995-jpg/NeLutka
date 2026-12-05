import AppKit
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SyncViewModel {
    private let service: SyncService

    private(set) var status: SyncStatus
    private(set) var lastSyncDate: Date?
    private(set) var folderName: String?
    private(set) var statusMessage: String

    init(modelContext: ModelContext) {
        let service = SyncService.shared ?? SyncService(modelContext: modelContext)
        if SyncService.shared == nil {
            SyncService.shared = service
        }
        self.service = service
        status = service.status
        lastSyncDate = service.lastSyncDate
        folderName = service.folderName
        statusMessage = service.statusMessage
        service.observeStatus { [weak self] in
            self?.refresh()
        }
    }

    func syncNow() {
        service.syncNow()
        refresh()
    }

    /// Адрес уже выбранного каталога: так делает fileImporter на экране настроек.
    func selectSharedFolder(_ url: URL) {
        service.selectFolder(url)
        refresh()
    }

    /// Запасной выбор папки, если экран не показывает свой диалог.
    func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "Выбрать"
        panel.message = "Выберите общую папку в iCloud Drive"
        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            Task { @MainActor in
                self?.selectSharedFolder(url)
            }
        }
    }

    private func refresh() {
        status = service.status
        lastSyncDate = service.lastSyncDate
        folderName = service.folderName
        statusMessage = service.statusMessage
    }
}
