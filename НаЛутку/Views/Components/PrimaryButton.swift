import SwiftUI

enum NLButtonStyle {
    case primary
    case secondary
    case destructive
}

/// Основная кнопка: эвкалиптовая заливка с мягким стеклянным бликом.
/// Вторичная — стекло с эвкалиптовой обводкой.
struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    var style: NLButtonStyle = .primary
    var action: () -> Void

    init(_ title: String, systemImage: String? = nil, style: NLButtonStyle = .primary, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .frame(minHeight: 38)
        }
        .buttonStyle(NLButtonChrome(style: style))
    }
}

struct NLButtonChrome: ButtonStyle {
    var style: NLButtonStyle

    func makeBody(configuration: Configuration) -> some View {
        NLButtonBody(configuration: configuration, style: style)
    }
}

/// Тело кнопки вынесено в отдельный View: у стиля нет состояния, а подсветке при наведении оно нужно.
private struct NLButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let style: NLButtonStyle

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        configuration.label
            .foregroundStyle(foreground)
            .background { background(shape: shape) }
            .overlay { stroke(shape: shape) }
            .overlay {
                shape.fill(Color.white.opacity(isHovering && isEnabled ? (style == .primary ? 0.14 : 0.18) : 0))
                    .allowsHitTesting(false)
            }
            .shadow(color: style == .primary ? Theme.accent.opacity(isHovering ? 0.5 : 0.35) : .clear, radius: 10, x: 0, y: 4)
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: isHovering)
            .contentShape(shape)
            .onHover { isHovering = $0 }
    }

    private var foreground: Color {
        switch style {
        case .primary: return Theme.buttonText
        case .secondary: return Theme.textPrimary
        case .destructive: return Theme.expenseText
        }
    }

    @ViewBuilder
    private func background(shape: RoundedRectangle) -> some View {
        switch style {
        case .primary:
            shape.fill(Theme.buttonFill)
            shape.fill(
                LinearGradient(
                    colors: [Color.white.opacity(0.28), Color.white.opacity(0)],
                    startPoint: .top,
                    endPoint: .center
                )
            )
        case .secondary, .destructive:
            shape.fill(Theme.fieldFill)
        }
    }

    @ViewBuilder
    private func stroke(shape: RoundedRectangle) -> some View {
        switch style {
        case .primary:
            shape.strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
        case .secondary:
            shape.strokeBorder(Theme.accentStrong.opacity(0.85), lineWidth: 1)
        case .destructive:
            shape.strokeBorder(Theme.expense.opacity(0.8), lineWidth: 1)
        }
    }
}

/// Кнопка «Сохранить» с короткой отметкой «Сохранено», чтобы было видно, что действие выполнено.
@MainActor
struct SaveConfirmButton: View {
    var title = "Сохранить"
    var action: () -> Void

    @State private var showsConfirmation = false
    @State private var resetTask: Task<Void, Never>?

    var body: some View {
        PrimaryButton(
            showsConfirmation ? "Сохранено" : title,
            systemImage: "checkmark"
        ) {
            action()
            showsConfirmation = true
            resetTask?.cancel()
            resetTask = Task {
                try? await Task.sleep(for: .seconds(1.6))
                if !Task.isCancelled { showsConfirmation = false }
            }
        }
        .onDisappear { resetTask?.cancel() }
    }
}
