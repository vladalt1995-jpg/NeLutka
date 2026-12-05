import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct SettingsView: View {
    @Environment(ApartmentViewModel.self) private var apartment
    @Environment(TransactionsViewModel.self) private var transactions
    @Environment(SyncViewModel.self) private var sync
    @Environment(DashboardViewModel.self) private var dashboard

    @State private var showFolderPicker = false
    @State private var showCategoryEditor = false

    var body: some View {
        ScreenContainer(
            title: "Настройки",
            subtitle: "Счёт, тариф, категории и синхронизация",
            content: {
                accountCard
                tariffCard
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
    }

    private var accountCard: some View {
        @Bindable var dashboard = dashboard
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Карта Т-Банка", symbol: "creditcard.fill")
            HStack(alignment: .bottom, spacing: 16) {
                AmountField("Сколько сейчас на счету", value: $dashboard.openingBalance)
                    .frame(maxWidth: 280)
                GlassDateField(title: "Дата, на которую задан остаток", date: $dashboard.openingBalanceDate)
                PrimaryButton("Сохранить", systemImage: "checkmark") { dashboard.saveOpeningBalance() }
                Spacer()
            }
            Text("Дальше остаток меняют доходы и расходы после этой даты. Зарплата не удваивается, если она уже есть транзакцией. «Можно потратить» от этого числа не зависит.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var tariffCard: some View {
        @Bindable var apartment = apartment
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Тариф электричества", symbol: "bolt.fill")
            HStack(alignment: .bottom, spacing: 16) {
                AmountField("Цена за кВт·ч", value: $apartment.electricityTariff, unit: "₽/кВт·ч")
                    .frame(maxWidth: 260)
                PrimaryButton("Сохранить", systemImage: "checkmark") { apartment.save() }
                Spacer()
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
                            Spacer()
                            Text(category.isIncome ? "Доход" : "Расход")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                            RowMenu(onEdit: nil, onDelete: { transactions.deleteCategory(category) })
                        }
                        .padding(.vertical, 8)
                        Divider().overlay(Theme.glassStroke)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var syncCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Синхронизация iCloud Drive", symbol: "icloud")
            SyncStatusView()

            if let folder = sync.folderName {
                Label(folder, systemImage: "folder")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textPrimary)
            }

            HStack(spacing: 10) {
                PrimaryButton("Выбрать общую папку…", systemImage: "folder.badge.plus") {
                    showFolderPicker = true
                }
                PrimaryButton("Синхронизировать", systemImage: "arrow.triangle.2.circlepath", style: .secondary) {
                    sync.syncNow()
                }
                .disabled(sync.status == .notConfigured || sync.status == .syncing)
            }
            Text("Файл «НаЛутку.json» хранится в общей папке iCloud Drive. Выберите ту же папку на обоих компьютерах.")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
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

    var body: some View {
        EditorSheet(
            title: "Новая категория",
            canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty,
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
                                    Circle().strokeBorder(Theme.accent, lineWidth: icon == symbol ? 2 : 0)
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
            name: name.trimmingCharacters(in: .whitespaces),
            icon: icon,
            color: "#7A9E7E",
            isIncome: isIncome
        )
        dismiss()
    }
}
