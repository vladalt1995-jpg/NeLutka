# Структура проекта «НаЛутку»

```
НаЛутку/
├── НаЛутку.xcodeproj
├── НаЛутку/
│   ├── App/
│   │   ├── НаЛуткуApp.swift
│   │   └── AppState.swift
│   │
│   ├── Models/
│   │   ├── Transaction.swift
│   │   ├── Category.swift
│   │   ├── Salary.swift
│   │   ├── Loan.swift
│   │   ├── LoanPayment.swift
│   │   ├── ApartmentExpense.swift
│   │   ├── SavingsGoal.swift
│   │   └── Settings.swift
│   │
│   ├── ViewModels/
│   │   ├── DashboardViewModel.swift
│   │   ├── TransactionsViewModel.swift
│   │   ├── SalariesViewModel.swift
│   │   ├── LoansViewModel.swift
│   │   ├── ApartmentViewModel.swift
│   │   ├── SavingsViewModel.swift
│   │   └── SyncViewModel.swift
│   │
│   ├── Views/
│   │   ├── Dashboard/
│   │   │   ├── DashboardView.swift
│   │   │   ├── AvailableToSpendCard.swift
│   │   │   ├── ExpenseChartView.swift
│   │   │   └── UpcomingPaymentsView.swift
│   │   │
│   │   ├── Transactions/
│   │   │   ├── TransactionsListView.swift
│   │   │   └── TransactionEditorView.swift
│   │   │
│   │   ├── Salaries/
│   │   │   ├── SalariesListView.swift
│   │   │   └── SalaryEditorView.swift
│   │   │
│   │   ├── Loans/
│   │   │   ├── LoansListView.swift
│   │   │   └── LoanDetailView.swift
│   │   │
│   │   ├── Apartment/
│   │   │   ├── ApartmentView.swift
│   │   │   ├── ElectricityMeterView.swift
│   │   │   └── ZhkuRentView.swift
│   │   │
│   │   ├── Savings/
│   │   │   ├── SavingsListView.swift
│   │   │   └── SavingsGoalEditorView.swift
│   │   │
│   │   ├── Settings/
│   │   │   └── SettingsView.swift
│   │   │
│   │   └── Components/
│   │       ├── CategoryPicker.swift
│   │       ├── AmountField.swift
│   │       ├── SyncStatusView.swift
│   │       └── PrimaryButton.swift
│   │
│   ├── Services/
│   │   ├── SyncService.swift          // iCloud Drive file sync
│   │   ├── CalculationService.swift   // «Можно потратить», аннуитет, электричество
│   │   └── CategoryService.swift      // предустановленные категории
│   │
│   ├── Resources/
│   │   ├── Assets.xcassets
│   │   └── DefaultCategories.json
│   │
│   └── Supporting Files/
│       └── Info.plist
│
├── НаЛуткуTests/
│   ├── CalculationServiceTests.swift
│   └── SyncServiceTests.swift
│
└── docs/
    ├── SPEC.md
    └── DESIGN.md
```

## Ключевые принципы структуры

- **Models** — чистые SwiftData `@Model`
- **ViewModels** — вся логика экранов (`@Observable`)
- **Views** — только UI, разбиты по фичам
- **Services** — синхронизация и расчёты вынесены отдельно
- **Components** — переиспользуемые элементы интерфейса

## Следующие шаги в Cursor

1. Создать новый macOS App проект (SwiftUI + SwiftData)
2. Разложить папки как выше
3. Начать с `Models/` и `CategoryService`
4. Дальше — `Dashboard` + расчёт «Можно потратить»

Готов набросать код основных моделей или `DESIGN.md` — говори.
