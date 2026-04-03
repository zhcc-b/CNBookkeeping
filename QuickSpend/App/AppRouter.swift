import Foundation

@MainActor
final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .today

    func handle(url: URL) {
        guard url.scheme == "quickspend" else { return }

        switch url.host {
        case "add":
            selectedTab = .add
        case "history", "transactions":
            selectedTab = .transactions
        default:
            selectedTab = .today
        }
    }
}
