import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SalariesViewModel {
    private let modelContext: ModelContext

    /// По убыванию даты.
    private(set) var salaries: [Salary] = []

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
        DataBus.shared.observe { [weak self] _ in
            self?.reload()
        }
    }

    func reload() {
        let fetched = (try? modelContext.fetch(FetchDescriptor<Salary>())) ?? []
        salaries = fetched.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.createdAt > rhs.createdAt
        }
    }

    func displayName(for person: Person) -> String {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        let stored = person == .husband ? settings.husbandDisplayName : settings.wifeDisplayName
        let trimmed = stored.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? person.fallbackName : trimmed
    }

    func setDisplayName(_ name: String, for person: Person) {
        let settings = SettingsStore.fetchOrCreate(in: modelContext)
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = trimmed.isEmpty ? person.fallbackName : trimmed
        switch person {
        case .husband: settings.husbandDisplayName = value
        case .wife: settings.wifeDisplayName = value
        }
        LocalStore.commit(modelContext)
    }

    func add(person: Person, date: Date, amount: Decimal, comment: String?) {
        let salary = Salary(person: person, date: date, amount: amount, comment: normalizedComment(comment))
        modelContext.insert(salary)
        LocalStore.commit(modelContext)
    }

    func update(_ salary: Salary, person: Person, date: Date, amount: Decimal, comment: String?) {
        salary.person = person
        salary.date = date
        salary.amount = amount
        salary.comment = normalizedComment(comment)
        salary.updatedAt = SyncClock.now()
        LocalStore.commit(modelContext)
    }

    func delete(_ salary: Salary) {
        modelContext.delete(salary)
        LocalStore.commit(modelContext)
    }
}
