import SwiftUI

enum TabViewEnum: Hashable {
    case home, explore, report

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .explore: return "safari"
        case .report: return "chart.bar.fill"
        }
    }

    var label: String {
        switch self {
        case .home: return "Home"
        case .explore: return "Explore"
        case .report: return "Report"
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab: TabViewEnum = .home

    private let homeView: HomeView
    private let exploreView: ExporeView
    private let exploreDestination: (AppRoute) -> AnyView
    private let quizView: QuizView

    init(
        homeView: HomeView,
        exploreView: ExporeView,
        exploreDestination: @escaping (AppRoute) -> AnyView,
        quizView: QuizView
    ) {
        self.homeView = homeView
        self.exploreView = exploreView
        self.exploreDestination = exploreDestination
        self.quizView = quizView
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            modernTabView
        } else {
            legacyTabView
        }
    }

    // MARK: - iOS 26+ (Native TabView with Liquid Glass)

    @available(iOS 26.0, *)
    private var modernTabView: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house.fill", value: .home) {
                AppRouterView(
                    destination: { _ in AnyView(EmptyView()) }
                ) { homeView }
            }

            Tab("Explore", systemImage: "safari", value: .explore) {
                AppRouterView(
                    destination: exploreDestination
                ) { exploreView }
            }

            Tab("Report", systemImage: "chart.bar.fill", value: .report) {
                AppRouterView(
                    destination: { _ in AnyView(EmptyView()) }
                ) {
                    quizView
                }
            }
        }
        .tint(Color(hex: "3EA5EF"))
        .contentMargins(0)
        .toolbarBackground(.hidden, for: .tabBar)
    }

    // MARK: - iOS 18–25 (Custom Pill Tab Bar)

    private var legacyTabView: some View {
        ZStack(alignment: .bottom) {
            tabContent

            PillTabBar(selectedTab: $selectedTab)
                .padding(.bottom, 8)
        }
    }

    private var tabContent: some View {
        ZStack {
            AppRouterView(
                destination: { _ in AnyView(EmptyView()) }
            ) { homeView }
            .opacity(selectedTab == .home ? 1 : 0)

            AppRouterView(
                destination: exploreDestination
            ) { exploreView }
            .opacity(selectedTab == .explore ? 1 : 0)

            AppRouterView(
                destination: { _ in AnyView(EmptyView()) }
            ) {
                quizView
            }
            .opacity(selectedTab == .report ? 1 : 0)
        }
    }
}

// MARK: - Pill Tab Bar (iOS 18–25)

private struct PillTabBar: View {
    @Binding var selectedTab: TabViewEnum

    var body: some View {
        HStack(spacing: 0) {
            ForEach([TabViewEnum.home, .explore, .report], id: \.self) { tab in
                tabButton(tab)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.6), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        )
        .padding(.horizontal, 24)
    }

    private func tabButton(_ tab: TabViewEnum) -> some View {
        let isActive = selectedTab == tab
        return Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 6) {
                Image(systemName: tab.icon)
                    .font(.system(size: 20))
                    .foregroundStyle(
                        isActive
                            ? AppColor.Brand.primary : AppColor.textTertiary
                    )

                Text(tab.label)
                    .font(
                        isActive
                            ? AppFont.custom(
                                size: 11,
                                weight: .bold,
                                relativeTo: .caption2
                            )
                            : AppFont.custom(
                                size: 11,
                                weight: .medium,
                                relativeTo: .caption2
                            )
                    )
                    .foregroundStyle(
                        isActive
                            ? AppColor.Brand.primary : AppColor.textTertiary
                    )
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}
