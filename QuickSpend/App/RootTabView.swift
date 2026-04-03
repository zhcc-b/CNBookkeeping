import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        ZStack {
            AppScreenBackground()

            Group {
                switch router.selectedTab {
                case .today:
                    HomeView()
                case .add:
                    AddExpenseView()
                case .transactions:
                    TransactionsView()
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            FloatingTabBar(selection: $router.selectedTab)
        }
    }
}
