import Foundation
import SwiftData

struct PresetCategory: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var icon: String
    var color: String
    var isIncome: Bool
}

@MainActor
enum CategoryService {
    /// Имена, символы и цвета расходов — из SPEC. Доходы в таблице SPEC не расписаны:
    /// иконки `banknote` и `plus.circle`, цвет «зелёный».
    static let presets: [PresetCategory] = [
        preset("11111111-0001-4000-8000-000000000001", "Жрачка", "cart", "зелёный", false),
        preset("11111111-0001-4000-8000-000000000002", "Рестораны", "fork.knife", "оранжевый", false),
        preset("11111111-0001-4000-8000-000000000003", "Доставка еды", "shippingbox", "жёлтый", false),
        preset("11111111-0001-4000-8000-000000000004", "Энергетики", "bolt.fill", "красный", false),
        preset("11111111-0001-4000-8000-000000000005", "Электронки", "laptopcomputer", "синий", false),
        preset("11111111-0001-4000-8000-000000000006", "Собака", "pawprint", "коричневый", false),
        preset("11111111-0001-4000-8000-000000000007", "Развлечения", "gamecontroller", "фиолетовый", false),
        preset("11111111-0001-4000-8000-000000000008", "Поездки", "airplane", "голубой", false),
        preset("11111111-0001-4000-8000-000000000009", "Связь", "phone", "серый", false),
        preset("11111111-0001-4000-8000-00000000000A", "Кредиты", "creditcard", "тёмно-красный", false),
        preset("11111111-0001-4000-8000-00000000000B", "Одежда", "tshirt", "розовый", false),
        preset("11111111-0001-4000-8000-00000000000C", "Аптека", "cross.case", "зелёный", false),
        preset("11111111-0001-4000-8000-00000000000D", "Бытовуха", "house", "бежевый", false),
        preset("11111111-0001-4000-8000-00000000000E", "Непредвиденные расходы", "exclamationmark.triangle", "оранжевый", false),
        preset("11111111-0001-4000-8000-00000000000F", "Интернет", "wifi", "синий", false),
        preset("11111111-0001-4000-8000-000000000010", "Дань за коробку", "building.2", "серый", false),
        preset("11111111-0001-4000-8000-000000000011", "ЖКУ", "drop", "голубой", false),
        preset("11111111-0001-4000-8000-000000000012", "Пк Клуб", "desktopcomputer", "фиолетовый", false),
        preset("11111111-0001-4000-8000-000000000013", "Алкоголь", "wineglass", "красный", false),
        preset("11111111-0001-4000-8000-000000000014", "Зарплата", "banknote", "зелёный", true),
        preset("11111111-0001-4000-8000-000000000015", "Прочие доходы", "plus.circle", "зелёный", true),
    ]

    /// Один раз. Повторный запуск и приход категорий из файла ничего не дублируют.
    @discardableResult
    static func seedIfNeeded(in context: ModelContext) -> Bool {
        let settings = SettingsStore.fetchOrCreate(in: context)
        if settings.didSeedCategories { return false }

        let existing = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        guard existing.isEmpty else {
            settings.didSeedCategories = true
            try? context.save()
            return false
        }

        let now = SyncClock.now()
        for item in presets {
            let category = Category(
                id: item.id,
                name: item.name,
                icon: item.icon,
                color: item.color,
                isIncome: item.isIncome,
                createdAt: now,
                updatedAt: now
            )
            context.insert(category)
        }
        settings.didSeedCategories = true
        settings.dataUpdatedAt = now
        try? context.save()
        return true
    }

    private static func preset(_ id: String, _ name: String, _ icon: String, _ color: String, _ isIncome: Bool) -> PresetCategory {
        PresetCategory(id: UUID(uuidString: id)!, name: name, icon: icon, color: color, isIncome: isIncome)
    }
}
