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
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        configuration.label
            .foregroundStyle(foreground)
            .background { background(shape: shape) }
            .overlay { stroke(shape: shape) }
            .shadow(color: style == .primary ? Theme.accent.opacity(0.35) : .clear, radius: 10, x: 0, y: 4)
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(shape)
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
            shape.fill(.ultraThinMaterial)
            shape.fill(Theme.glassTint)
        }
    }

    @ViewBuilder
    private func stroke(shape: RoundedRectangle) -> some View {
        switch style {
        case .primary:
            shape.strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
        case .secondary:
            shape.strokeBorder(Theme.accent.opacity(0.8), lineWidth: 1)
        case .destructive:
            shape.strokeBorder(Theme.expense.opacity(0.8), lineWidth: 1)
        }
    }
}
