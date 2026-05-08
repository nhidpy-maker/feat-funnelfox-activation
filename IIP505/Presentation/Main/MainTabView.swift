import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: HomeTab = .home
    @State private var tabBarHeight: CGFloat = 0

    private let homeView: HomeView
    private let exploreView: ExporeView
    private let exploreDestination: (AppRoute) -> AnyView

    init(
        homeView: HomeView,
        exploreView: ExporeView,
        exploreDestination: @escaping (AppRoute) -> AnyView
    ) {
        self.homeView = homeView
        self.exploreView = exploreView
        self.exploreDestination = exploreDestination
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
            AppRouterView(
                bottomInset: tabBarHeight,
                destination: { _ in AnyView(EmptyView()) }
            ) { homeView }
                .opacity(selectedTab == .home ? 1 : 0)

            AppRouterView(
                bottomInset: tabBarHeight,
                destination: exploreDestination
            ) { exploreView }
                .opacity(selectedTab == .explore ? 1 : 0)

            AppRouterView(
                bottomInset: tabBarHeight,
                destination: { _ in AnyView(EmptyView()) }
            ) {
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
