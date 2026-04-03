import SwiftUI

struct WidgetKeypadButton: View {
    enum Style {
        case normal
        case operation
        case subtle
        case prominent
    }

    @Environment(\.colorScheme) private var colorScheme
    let title: String
    var systemImage: String?
    var style: Style = .normal
    var subtitle: String?
    var minHeight: CGFloat = 56

    var body: some View {
        ZStack(alignment: .center) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(backgroundGradient)

            VStack(spacing: subtitle == nil ? 0 : 2) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                } else {
                    Text(title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }

                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(foregroundColor.opacity(0.72))
                }
            }
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 8)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .frame(maxWidth: .infinity, minHeight: minHeight)
    }

    private var foregroundColor: Color {
        AppTheme.calculatorKeyForeground(for: resolvedStyle)
    }

    private var borderColor: Color {
        AppTheme.calculatorKeyBorder(for: resolvedStyle, colorScheme: colorScheme)
    }

    private var backgroundGradient: LinearGradient {
        AppTheme.calculatorKeyBackground(for: resolvedStyle, colorScheme: colorScheme)
    }

    private var resolvedStyle: AppTheme.CalculatorKeyStyle {
        switch style {
        case .normal:
            return .normal
        case .operation:
            return .operation
        case .subtle:
            return .subtle
        case .prominent:
            return .prominent
        }
    }
}
