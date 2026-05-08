import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: HomeTab = .home
    private let homeView: HomeView
    private let productView: ProductView
    private let usersView: UsersView

    init(homeView: HomeView, productView: ProductView, usersView: UsersView) {
        self.homeView = homeView
        self.productView = productView
        self.usersView = usersView
    }

    var body: some View {
        tabContent
            .safeAreaInset(edge: .bottom, spacing: 0) {
//                HomeTabBarView(selectedTab: $selectedTab)
            }
    }

    private var tabContent: some View {
        ZStack {
            AppRouterView { homeView }
                .opacity(selectedTab == .home ? 1 : 0)
            AppRouterView { productView }
                .opacity(selectedTab == .explore ? 1 : 0)
            AppRouterView { usersView }
                .opacity(selectedTab == .report ? 1 : 0)
        }
    }
}
