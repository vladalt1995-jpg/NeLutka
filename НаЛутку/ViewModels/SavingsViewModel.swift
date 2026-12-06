import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SavingsViewModel {
    private let modelContext: ModelContext

    private(set) var goals: [SavingsGoal] = []

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        reload()
        DataBus.shared.observe { [weak self] _ in
            self?.reload()
        }
    }

    func reload() {
        let fetched = (try? modelContext.fetch(FetchDescriptor<SavingsGoal>())) ?? []
        goals = fetched.sorted { $0.createdAt > $1.createdAt }
    }

    func add(name: String, targetAmount: Decimal?, icon: String?, color: String?) {
        let goal = SavingsGoal(
            name: trimmedName(name),
            targetAmount: targetAmount,
            currentAmount: 0,
            icon: blankToNil(icon),
            color: blankToNil(color)
        )
        modelContext.insert(goal)
        LocalStore.commit(modelContext)
    }

    func update(_ goal: SavingsGoal, name: String, targetAmount: Decimal?, icon: String?, color: String?) {
        goal.name = trimmedName(name)
        goal.targetAmount = targetAmount
        goal.icon = blankToNil(icon)
        goal.color = blankToNil(color)
        goal.updatedAt = SyncClock.now()
        LocalStore.commit(modelContext)
    }

    func delete(_ goal: SavingsGoal) {
        modelContext.delete(goal)
        LocalStore.commit(modelContext)
    }

    func deposit(_ goal: SavingsGoal, amount: Decimal) {
        guard amount > 0 else { return }
        goal.currentAmount += amount
        LocalStore.commit(modelContext)
    }

    func withdraw(_ goal: SavingsGoal, amount: Decimal) {
        guard amount > 0 else { return }
        let next = goal.currentAmount - amount
        goal.currentAmount = next > 0 ? next : 0
        LocalStore.commit(modelContext)
    }

    private func trimmedName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Копилка" : trimmed
    }

    private func blankToNil(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}
