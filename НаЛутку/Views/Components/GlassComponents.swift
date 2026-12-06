import SwiftUI

/// Контейнер экрана: заголовок, подзаголовок, кнопки справа и прокручиваемое содержимое.
struct ScreenContainer<Trailing: View, Content: View>: View {
    let title: String
    var subtitle: String?
    private let trailing: Trailing
    private let content: Content

    init(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
        self.content = content()
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)
            }
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.spacing) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        titleBlock
                        Spacer(minLength: 12)
                        trailing
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        titleBlock
                        trailing
                    }
                }
                content
            }
            .frame(maxWidth: 1040, alignment: .leading)
            .padding(.horizontal, 36)
            .padding(.vertical, 32)
            .frame(maxWidth: .infinity)
        }
        .scrollContentBackground(.hidden)
        .navigationTitle(title)
    }
}

extension ScreenContainer where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.init(title: title, subtitle: subtitle, trailing: { EmptyView() }, content: content)
    }
}

/// Пустое состояние со значком, подсказкой и необязательной кнопкой.
struct EmptyStateView: View {
    let symbol: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            CategoryIcon(symbol: symbol, size: 64)
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)
            if let actionTitle, let action {
                PrimaryButton(actionTitle, systemImage: "plus", action: action)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .glassCard(radius: Theme.heroRadius, padding: 24)
        .accessibilityElement(children: .contain)
    }
}

/// Сумма крупными цифрами с табличными числами.
struct MoneyText: View {
    let amount: Decimal
    var size: CGFloat = 17
    var weight: Font.Weight = .semibold
    var color: Color = Theme.textPrimary
    var signed = false
    /// Для крупных «ключевых» чисел: цифры плавно перекатываются при смене суммы.
    var animatesChange = false

    var body: some View {
        let text = Text(signed ? amount.rubSigned : amount.rub)
            .font(.system(size: size, weight: weight))
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .truncationMode(.tail)
        if animatesChange {
            text.smoothChange(amount)
        } else {
            text
        }
    }
}

/// Заголовок секции внутри карточки.
struct SectionTitle: View {
    let text: String
    var symbol: String?

    var body: some View {
        HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.icon)
            }
            Text(text)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
        }
    }
}

/// Оболочка формы-листа: заголовок, содержимое, кнопки «Отмена» и «Сохранить».
/// Если сохранить нельзя, `validationHint` объясняет, чего не хватает.
struct EditorSheet<Content: View>: View {
    let title: String
    var saveTitle = "Сохранить"
    var canSave = true
    var validationHint: String?
    var onCancel: () -> Void
    var onSave: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    content
                }
                .padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)

            HStack(spacing: 12) {
                if !canSave, let validationHint {
                    Label(validationHint, systemImage: "info.circle")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                PrimaryButton("Отмена", style: .secondary, action: onCancel)
                    .keyboardShortcut(.cancelAction)
                PrimaryButton(saveTitle, systemImage: "checkmark", action: onSave)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
        }
        .padding(28)
        .frame(width: 520)
        .frame(minHeight: 340, maxHeight: 720)
        .background(AppBackground())
    }
}

/// Плоская подложка поля ввода: без материала, чтобы листы открывались без задержки.
struct FieldChrome: ViewModifier {
    var isFocused = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(shape.fill(Theme.fieldFill))
            .overlay(shape.strokeBorder(isFocused ? Theme.accent : Theme.hairline, lineWidth: isFocused ? 1.5 : 1))
    }
}

extension View {
    func fieldChrome(isFocused: Bool = false) -> some View {
        modifier(FieldChrome(isFocused: isFocused))
    }
}

/// Подписанное текстовое поле в стеклянном стиле.
struct GlassTextField: View {
    let title: String
    @Binding var text: String
    var prompt = ""
    var maxLength = 80
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 15))
                .foregroundStyle(Theme.textPrimary)
                .focused($isFocused)
                .fieldChrome(isFocused: isFocused)
                .onChange(of: text) { _, newValue in
                    if newValue.count > maxLength { text = String(newValue.prefix(maxLength)) }
                }
        }
    }
}

/// Подписанный выбор даты.
struct GlassDateField: View {
    let title: String
    @Binding var date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            DatePicker("", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .datePickerStyle(.field)
                .environment(\.locale, Money.locale)
                .accessibilityLabel(title)
        }
    }
}

/// Небольшая кнопка-иконка для строк списков (изменить, удалить).
struct RowMenu: View {
    var onEdit: (() -> Void)?
    var onDelete: () -> Void

    var body: some View {
        Menu {
            if let onEdit {
                Button("Изменить", systemImage: "pencil", action: onEdit)
            }
            Button("Удалить", systemImage: "trash", role: .destructive, action: onDelete)
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Действия")
        .accessibilityLabel("Действия")
    }
}

/// Подтверждение удаления: данные денежные, одним кликом удалять нельзя.
extension View {
    func confirmDelete<Item>(
        _ item: Binding<Item?>,
        title: String,
        message: @escaping (Item) -> String,
        onConfirm: @escaping (Item) -> Void
    ) -> some View {
        confirmationDialog(
            title,
            isPresented: Binding(
                get: { item.wrappedValue != nil },
                set: { if !$0 { item.wrappedValue = nil } }
            ),
            titleVisibility: .visible,
            presenting: item.wrappedValue
        ) { value in
            Button("Удалить", role: .destructive) { onConfirm(value) }
            Button("Отмена", role: .cancel) {}
        } message: { value in
            Text(message(value))
        }
    }
}
