import SwiftUI

struct ScreenHeader: View {
    @Environment(\.colorScheme) private var colorScheme
    let eyebrow: String
    let title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(eyebrow.uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .tracking(1.2)

                Text(title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
            }

            Spacer(minLength: 12)

            if let trailing {
                Text(trailing)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        AppTheme.calculatorKeyBackground(for: .subtle, colorScheme: colorScheme),
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                AppTheme.calculatorKeyBorder(for: .subtle, colorScheme: colorScheme),
                                lineWidth: 0.9
                            )
                    }
            }
        }
    }
}
