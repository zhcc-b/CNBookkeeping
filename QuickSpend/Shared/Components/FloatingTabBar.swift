import SwiftUI

enum AppTab: CaseIterable {
    case today
    case add
    case transactions

    var title: String {
        switch self {
        case .today: "Today"
        case .add: "Add"
        case .transactions: "History"
        }
    }

    var icon: String {
        switch self {
        case .today: "sun.max.fill"
        case .add: "plus.circle.fill"
        case .transactions: "list.bullet.rectangle.portrait.fill"
        }
    }
}

struct FloatingTabBar: View {
    @Binding var selection: AppTab
    @State private var scrubbedTab: AppTab?
    @State private var isDraggingTabs = false

    var body: some View {
        GeometryReader { geometry in
            let tabs = AppTab.allCases
            let activeTab = scrubbedTab ?? selection
            let tabWidth = max((geometry.size.width - 40 - 20 - (CGFloat(tabs.count - 1) * 10)) / CGFloat(tabs.count), 0)
            let activeIndex = CGFloat(tabs.firstIndex(of: activeTab) ?? 0)
            let activeOffset = (tabWidth + 10) * activeIndex
            let gesture = DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    if !isDraggingTabs {
                        isDraggingTabs = true
                        scrubbedTab = selection
                    }

                    let newTab = tabForLocation(
                        value.location.x,
                        totalWidth: geometry.size.width,
                        tabs: tabs
                    )
                    if scrubbedTab != newTab {
                        withAnimation(.interactiveSpring(response: 0.22, dampingFraction: 0.9)) {
                            scrubbedTab = newTab
                        }
                    }
                }
                .onEnded { _ in
                    if let scrubbedTab {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
                            selection = scrubbedTab
                        }
                    }
                    isDraggingTabs = false
                    scrubbedTab = nil
                }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                AppTheme.accent.opacity(0.92),
                                AppTheme.accentSoft.opacity(0.86),
                                Color.white.opacity(0.18)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: tabWidth, height: 52)
                    .overlay {
                        Capsule()
                            .strokeBorder(Color.white.opacity(0.24), lineWidth: 1)
                    }
                    .offset(x: activeOffset)
                    .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.88), value: activeTab)

                HStack(spacing: 10) {
                    ForEach(tabs, id: \.self) { tab in
                        VStack(spacing: 7) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 17, weight: .semibold))

                            Text(tab.title)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(activeTab == tab ? .white : AppTheme.ink.opacity(0.72))
                        .frame(width: tabWidth)
                        .frame(height: 52)
                        .contentShape(Capsule())
                        .onTapGesture {
                            withAnimation(.interactiveSpring(response: 0.24, dampingFraction: 0.88)) {
                                selection = tab
                            }
                            scrubbedTab = nil
                        }
                    }
                }
            }
            .padding(10)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial.opacity(0.58))
                    .overlay(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.24),
                                AppTheme.glassTintBlue.opacity(0.08),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .clipShape(Capsule())
                    )
            )
            .overlay {
                Capsule()
                    .strokeBorder(Color.white.opacity(0.3), lineWidth: 0.9)
            }
            .contentShape(Capsule())
            .simultaneousGesture(gesture)
            .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.9), value: activeTab)
            .shadow(color: Color.black.opacity(0.06), radius: 22, y: 14)
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
        .frame(height: 76)
    }

    private func tabForLocation(_ x: CGFloat, totalWidth: CGFloat, tabs: [AppTab]) -> AppTab {
        let innerPadding: CGFloat = 10
        let contentWidth = max(1, totalWidth - (innerPadding * 2))
        let clampedX = min(max(x - innerPadding, 0), contentWidth - 1)
        let fraction = clampedX / contentWidth
        let rawIndex = Int(floor(fraction * CGFloat(tabs.count)))
        let index = min(max(rawIndex, 0), tabs.count - 1)
        return tabs[index]
    }
}
