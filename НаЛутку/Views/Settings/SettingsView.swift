import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct SettingsView: View {
    @Environment(ApartmentViewModel.self) private var apartment
    @Environment(TransactionsViewModel.self) private var transactions
    @Environment(SyncViewModel.self) private var sync
    @Environment(DashboardViewModel.self) private var dashboard
    @Environment(SalariesViewModel.self) private var salaries

    @State private var showFolderPicker = false
    @State private var showCategoryEditor = false
    @State private var pendingDelete: Category?

    var body: some View {
        ScreenContainer(
            title: "Настройки",
            subtitle: "Счёт, тариф, категории и синхронизация",
            content: {
                accountCard
                    .appearStagger(0)
                tariffCard
                    .appearStagger(1)
                namesCard
                    .appearStagger(2)
                categoriesCard
                syncCard
            }
        )
        .fileImporter(isPresented: $showFolderPicker, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result {
                sync.selectSharedFolder(url)
            }
        }
        .sheet(isPresented: $showCategoryEditor) {
            CategoryEditorSheet()
        }
        .confirmDelete(
            $pendingDelete,
            title: "Удалить категорию?",
            message: { "«\($0.name)» будет удалена. Транзакции с ней останутся без категории." },
            onConfirm: { transactions.deleteCategory($0) }
        )
    }

    private var accountCard: some View {
        @Bindable var dashboard = dashboard
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Карта Т-Банка", symbol: "creditcard.fill")
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .bottom, spacing: 16) {
                    AmountField("Сколько сейчас на счету", value: $dashboard.openingBalance)
                        .frame(maxWidth: 280)
                    GlassDateField(title: "Дата, на которую задан остаток", date: $dashboard.openingBalanceDate)
                    SaveConfirmButton { dashboard.saveOpeningBalance() }
                    Spacer(minLength: 0)
                }
                VStack(alignment: .leading, spacing: 14) {
                    AmountField("Сколько сейчас на счету", value: $dashboard.openingBalance)
                    GlassDateField(title: "Дата, на которую задан остаток", date: $dashboard.openingBalanceDate)
                    SaveConfirmButton { dashboard.saveOpeningBalance() }
                }
            }
            Text("Дальше остаток меняют только уже внесённые транзакции после этой даты. Запланированные зарплаты сами не прибавляются. «Можно потратить» считается отдельно.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var tariffCard: some View {
        @Bindable var apartment = apartment
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Тариф электричества", symbol: "bolt.fill")
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .bottom, spacing: 16) {
                    AmountField("Цена за кВт·ч", value: $apartment.electricityTariff, unit: "₽/кВт·ч")
                        .frame(maxWidth: 260)
                    SaveConfirmButton { apartment.save() }
                    Spacer(minLength: 0)
                }
                VStack(alignment: .leading, spacing: 14) {
                    AmountField("Цена за кВт·ч", value: $apartment.electricityTariff, unit: "₽/кВт·ч")
                    SaveConfirmButton { apartment.save() }
                }
            }
            Text("Используется при расчёте суммы по показаниям счётчика.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SectionTitle(text: "Категории", symbol: "tag")
                Spacer()
                PrimaryButton("Добавить", systemImage: "plus", style: .secondary) { showCategoryEditor = true }
            }

            if transactions.categories.isEmpty {
                Text("Категорий пока нет.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(transactions.categories, id: \.id) { category in
                        HStack(spacing: 12) {
                            CategoryIcon(symbol: category.icon, tint: Color(categoryColor: category.color), size: 34)
                            Text(category.name)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(category.isIncome ? "Доход" : "Расход")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                            RowMenu(onEdit: nil, onDelete: { pendingDelete = category })
                        }
                        .padding(.vertical, 8)
                        Divider().overlay(Theme.hairline)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var folderButton: some View {
        PrimaryButton("Выбрать общую папку…", systemImage: "folder.badge.plus") {
            showFolderPicker = true
        }
    }

    private var syncButton: some View {
        PrimaryButton("Синхронизировать", systemImage: "arrow.triangle.2.circlepath", style: .secondary) {
            sync.syncNow()
        }
        .disabled(sync.status == .notConfigured || sync.status == .syncing)
    }

    private var namesCard: some View {
        DisplayNamesCard()
    }

    private var syncCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Синхронизация iCloud Drive", symbol: "icloud")
            SyncStatusView()

            if let folder = sync.folderName {
                Label(folder, systemImage: "folder")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    folderButton
                    syncButton
                }
                VStack(alignment: .leading, spacing: 10) {
                    folderButton
                    syncButton
                }
            }
            Text("Файл «НаЛутку.json» хранится в общей папке iCloud Drive. Выберите ту же папку на обоих компьютерах.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}

/// Имена мужа и жены для списка зарплат.
@MainActor
struct DisplayNamesCard: View {
    @Environment(SalariesViewModel.self) private var salaries

    @State private var husband = ""
    @State private var wife = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Имена в зарплатах", symbol: "person.2")
            ColumnsLayout(minColumnWidth: 220, spacing: 16, maxColumns: 2) {
                GlassTextField(title: "Муж", text: $husband, prompt: Person.husband.fallbackName, maxLength: 30)
                GlassTextField(title: "Жена", text: $wife, prompt: Person.wife.fallbackName, maxLength: 30)
            }
            SaveConfirmButton {
                salaries.setDisplayName(husband, for: .husband)
                salaries.setDisplayName(wife, for: .wife)
                husband = salaries.displayName(for: .husband)
                wife = salaries.displayName(for: .wife)
            }
            Text("Если оставить поле пустым, будут показаны «Муж» и «Жена».")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .onAppear {
            husband = salaries.displayName(for: .husband)
            wife = salaries.displayName(for: .wife)
        }
    }
}

/// Добавление пользовательской категории.
@MainActor
struct CategoryEditorSheet: View {
    @Environment(TransactionsViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var isIncome = false
    @State private var icon = "tag"

    private static let icons = [
        "tag", "cart", "fork.knife", "house", "car", "gift", "pawprint", "airplane",
        "gamecontroller", "cross.case", "phone", "banknote"
    ]

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var validationHint: String? {
        if trimmedName.isEmpty { return "Введите название категории" }
        let exists = vm.categories.contains {
            $0.isIncome == isIncome && $0.name.compare(trimmedName, options: [.caseInsensitive, .diacriticInsensitive], locale: Money.locale) == .orderedSame
        }
        return exists ? "Такая категория уже есть" : nil
    }

    var body: some View {
        EditorSheet(
            title: "Новая категория",
            canSave: validationHint == nil,
            validationHint: validationHint,
            onCancel: { dismiss() },
            onSave: save
        ) {
            GlassTextField(title: "Название", text: $name, prompt: "Например, Подарки")

            Picker("Тип", selection: $isIncome) {
                Text("Расход").tag(false)
                Text("Доход").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            VStack(alignment: .leading, spacing: 8) {
                Text("Иконка")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 8)], spacing: 8) {
                    ForEach(Self.icons, id: \.self) { symbol in
                        Button {
                            icon = symbol
                        } label: {
                            CategoryIcon(symbol: symbol, size: 44)
                                .overlay {
                                    Circle().strokeBorder(Theme.accentStrong, lineWidth: icon == symbol ? 2 : 0)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(symbol)
                        .accessibilityAddTraits(icon == symbol ? .isSelected : [])
                    }
                }
            }
        }
    }

    private func save() {
        vm.addCategory(
            name: trimmedName,
            icon: icon,
            color: "#7A9E7E",
            isIncome: isIncome
        )
        dismiss()
    }
}
