import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: HomeTab = .home
    @State private var tabBarHeight: CGFloat = 0

    private let homeView: HomeView
    private let exploreView: ExporeView

    init(homeView: HomeView, exploreView: ExporeView) {
        self.homeView = homeView
        self.exploreView = exploreView
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            tabContent

            HomeTabBarView(selectedTab: $selectedTab)
                .background(tabBarHeightReader)
        }
        .onPreferenceChange(TabBarHeightKey.self) { tabBarHeight = $0 }
    }

    private var tabContent: some View {
        ZStack {
            AppRouterView(bottomInset: tabBarHeight) { homeView }
                .opacity(selectedTab == .home ? 1 : 0)

            AppRouterView(bottomInset: tabBarHeight) { exploreView }
                .opacity(selectedTab == .explore ? 1 : 0)

            AppRouterView(bottomInset: tabBarHeight) {
                Text("Report")
                    .font(.title)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .opacity(selectedTab == .report ? 1 : 0)
        }
    }

    // Đo chiều cao thực của tab bar để truyền xuống mỗi tab,
    // giúp ScrollView trong NavigationStack pad bottom đúng.
    private var tabBarHeightReader: some View {
        GeometryReader { proxy in
            Color.clear.preference(
                key: TabBarHeightKey.self,
                value: proxy.size.height
            )
        }
    }
}

private struct TabBarHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
