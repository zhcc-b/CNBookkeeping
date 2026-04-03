import SwiftUI

struct AppScreenBackground: View {
    var body: some View {
        ZStack {
            AppTheme.appChromeGradient

            Circle()
                .fill(AppTheme.glassTintBlue.opacity(0.18))
                .frame(width: 340, height: 340)
                .blur(radius: 22)
                .offset(x: 150, y: -260)

            Circle()
                .fill(AppTheme.glassTintMint.opacity(0.18))
                .frame(width: 300, height: 300)
                .blur(radius: 28)
                .offset(x: -130, y: 250)

            Circle()
                .fill(AppTheme.glassTintRose.opacity(0.12))
                .frame(width: 260, height: 260)
                .blur(radius: 30)
                .offset(x: 30, y: 120)

            Rectangle()
                .fill(.ultraThinMaterial.opacity(0.2))
        }
        .ignoresSafeArea()
    }
}
