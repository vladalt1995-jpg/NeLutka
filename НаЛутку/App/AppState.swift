import Foundation
import SwiftData

@MainActor
final class AppState {
    let container: ModelContainer
    let modelContext: ModelContext
    let dashboard: DashboardViewModel
    let transactions: TransactionsViewModel
    let salaries: SalariesViewModel
    let loans: LoansViewModel
    let apartment: ApartmentViewModel
    let savings: SavingsViewModel
    let sync: SyncViewModel

    init() {
        do {
            let schema = Schema([
                Transaction.self,
                Category.self,
                Salary.self,
                Loan.self,
                LoanPayment.self,
                ApartmentExpense.self,
                SavingsGoal.self,
                Settings.self,
            ])
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Не удалось открыть базу НаЛутку: \(error)")
        }

        let context = container.mainContext
        context.autosaveEnabled = true
        modelContext = context

        let service = SyncService(modelContext: context)
        SyncService.shared = service
        service.restoreFolder()
        service.importRemoteIfPresent()
        _ = CategoryService.seedIfNeeded(in: context)
        service.syncNow()

        dashboard = DashboardViewModel(modelContext: context)
        transactions = TransactionsViewModel(modelContext: context)
        salaries = SalariesViewModel(modelContext: context)
        loans = LoansViewModel(modelContext: context)
        apartment = ApartmentViewModel(modelContext: context)
        savings = SavingsViewModel(modelContext: context)
        sync = SyncViewModel(modelContext: context)
    }
}
