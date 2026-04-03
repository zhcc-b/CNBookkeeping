import SwiftUI

struct GlassPanel<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.ultraThinMaterial.opacity(0.58))
                    .overlay(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.28),
                                AppTheme.glassTintBlue.opacity(0.1),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.34), lineWidth: 0.9)
            }
            .shadow(color: Color.black.opacity(0.04), radius: 20, y: 10)
    }
}
