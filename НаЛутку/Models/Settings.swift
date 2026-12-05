import Foundation
import SwiftData

@Model
final class Settings {
    @Attribute(.unique) var singletonKey: String = "settings"
    var electricityTariffStorage: String = "0"
    var husbandDisplayName: String = "Муж"
    var wifeDisplayName: String = "Жена"
    /// Security-scoped bookmark выбранной папки. Только этот Mac, в JSON не пишется.
    var syncFolderBookmark: Data? = nil
    var lastSyncDate: Date? = nil
    /// Метка снимка для last-write-wins. Это не время последней успешной синхронизации.
    var dataUpdatedAt: Date = Date(timeIntervalSince1970: 0)
    var didSeedCategories: Bool = false

    var electricityTariff: Decimal {
        get { MoneyCoding.decimal(from: electricityTariffStorage) ?? 0 }
        set { electricityTariffStorage = MoneyCoding.string(from: newValue) }
    }

    init() {
        self.singletonKey = "settings"
        self.electricityTariffStorage = "0"
        self.husbandDisplayName = "Муж"
        self.wifeDisplayName = "Жена"
        self.dataUpdatedAt = Date(timeIntervalSince1970: 0)
        self.didSeedCategories = false
    }
}

@MainActor
enum SettingsStore {
    static func fetchOrCreate(in context: ModelContext) -> Settings {
        let descriptor = FetchDescriptor<Settings>()
        if let existing = try? context.fetch(descriptor).first {
            return existing
        }
        let settings = Settings()
        context.insert(settings)
        try? context.save()
        return settings
    }
}
