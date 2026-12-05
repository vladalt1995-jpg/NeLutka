import SwiftUI

/// Круглая иконка в полупрозрачном круге цвета Eucalyptus Light.
struct CategoryIcon: View {
    let symbol: String
    var tint: Color = Theme.accentStrong
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(Theme.eucalyptusLight.opacity(0.35))
            Circle().strokeBorder(Theme.glassStroke, lineWidth: 1)
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .medium))
                .foregroundStyle(tint)
        }
        .frame(width: size, height: size)
    }
}

/// Выбор категории: сетка стеклянных «чипов».
struct CategoryPicker: View {
    let categories: [Category]
    @Binding var selection: Category?
    var title: String = "Категория"

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)

            if categories.isEmpty {
                Text("Категорий пока нет. Добавьте их в настройках.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                    ForEach(categories, id: \.id) { category in
                        chip(for: category)
                    }
                }
            }
        }
    }

    private func chip(for category: Category) -> some View {
        let isSelected = selection?.id == category.id
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Button {
            selection = category
        } label: {
            HStack(spacing: 8) {
                CategoryIcon(symbol: category.icon, tint: Color(categoryColor: category.color), size: 26)
                Text(category.name)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background {
                shape.fill(.ultraThinMaterial)
                shape.fill(isSelected ? Theme.eucalyptusLight.opacity(0.35) : Theme.glassTint)
            }
            .overlay {
                shape.strokeBorder(isSelected ? Theme.accent : Theme.glassStroke, lineWidth: isSelected ? 1.5 : 1)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
