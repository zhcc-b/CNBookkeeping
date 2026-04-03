import SwiftUI

enum AppTheme {
    enum CalculatorKeyStyle {
        case normal
        case subtle
        case operation
        case prominent
    }

    static let accent = Color(red: 0.14, green: 0.39, blue: 0.94)
    static let accentSoft = Color(red: 0.34, green: 0.58, blue: 0.98)
    static let mist = Color(.secondarySystemBackground)
    static let ink = Color(.label)
    static let glassTintBlue = Color(red: 0.67, green: 0.84, blue: 1.0)
    static let glassTintMint = Color(red: 0.73, green: 0.95, blue: 0.9)
    static let glassTintRose = Color(red: 1.0, green: 0.84, blue: 0.88)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(.systemBackground),
                Color(.secondarySystemBackground),
                Color(.tertiarySystemBackground).opacity(0.92)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var appChromeGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(.systemBackground),
                Color(.secondarySystemBackground).opacity(0.96),
                Color(.tertiarySystemBackground).opacity(0.9)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func calculatorKeyBackground(
        for style: CalculatorKeyStyle,
        colorScheme: ColorScheme
    ) -> LinearGradient {
        switch style {
        case .prominent:
            return LinearGradient(
                colors: [
                    accent.opacity(0.92),
                    accentSoft.opacity(0.84),
                    Color.white.opacity(0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .operation:
            return LinearGradient(
                colors: [
                    accent.opacity(0.84),
                    accentSoft.opacity(0.76),
                    Color.white.opacity(0.1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .subtle:
            return LinearGradient(
                colors: [
                    Color.white.opacity(colorScheme == .dark ? 0.14 : 0.18),
                    glassTintBlue.opacity(colorScheme == .dark ? 0.04 : 0.06),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .normal:
            return LinearGradient(
                colors: [
                    Color.white.opacity(colorScheme == .dark ? 0.12 : 0.16),
                    glassTintBlue.opacity(colorScheme == .dark ? 0.06 : 0.1),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    static func calculatorKeyBorder(
        for style: CalculatorKeyStyle,
        colorScheme: ColorScheme
    ) -> Color {
        switch style {
        case .prominent:
            return Color.white.opacity(0.2)
        case .operation:
            return Color.white.opacity(0.18)
        case .subtle:
            return Color.white.opacity(colorScheme == .dark ? 0.14 : 0.24)
        case .normal:
            return Color.white.opacity(colorScheme == .dark ? 0.12 : 0.2)
        }
    }

    static func calculatorKeyForeground(for style: CalculatorKeyStyle) -> Color {
        switch style {
        case .prominent, .operation:
            return .white
        case .subtle:
            return .secondary
        case .normal:
            return ink
        }
    }
}
