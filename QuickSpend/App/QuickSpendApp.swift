import SwiftData
import SwiftUI

@main
struct QuickSpendApp: App {
    @StateObject private var router = AppRouter()
    private let sharedModelContainer = QuickSpendModelContainer.shared

    init() {
        QuickSpendBootstrapper.seedDefaultsIfNeeded(container: sharedModelContainer)
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .tint(AppTheme.accent)
                .environmentObject(router)
                .onOpenURL { router.handle(url: $0) }
        }
        .modelContainer(sharedModelContainer)
    }
}
