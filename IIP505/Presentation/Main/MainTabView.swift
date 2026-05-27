import SwiftUI
import FactoryKit

enum TabViewEnum: Hashable {
    case home, explore, report

    var icon: String {
        switch self {
        case .home: return "ic_home"
        case .explore: return "ic_explore"
        case .report: return "ic_report"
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
    @State private var homeRouter = Container.shared.homeRouter()
    @State private var exploreRouter = Container.shared.exploreRouter()
    @State private var reportRouter = Container.shared.reportRouter()
    @State private var reportViewModel = Container.shared.reportViewModel()

    private var isTabBarHidden: Bool {
        switch selectedTab {
        case .home: return !homeRouter.path.isEmpty
        case .explore: return !exploreRouter.path.isEmpty
        case .report: return !reportRouter.path.isEmpty
        }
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
            Tab("Home", systemImage: "house.fill", value: .home) { homeTab }
            Tab("Explore", systemImage: "safari", value: .explore) {
                exploreTab
            }
            Tab("Report", systemImage: "chart.bar.fill", value: .report) {
                reportTab
            }
        }
        .tint(Color(hex: "3EA5EF"))
        .contentMargins(0)
        .toolbarBackground(.hidden, for: .tabBar)
    }

    // MARK: - iOS 18–25 (Custom Pill Tab Bar)

    private var legacyTabView: some View {
        ZStack {
            homeTab.opacity(selectedTab == .home ? 1 : 0)
            exploreTab.opacity(selectedTab == .explore ? 1 : 0)
            reportTab.opacity(selectedTab == .report ? 1 : 0)
        }
    }

    // MARK: - Tab builders
    //
    // PillTabBar is attached as a safeAreaInset on the tab's ROOT view (inside
    // RouterView's NavigationStack). On push, NavigationStack swaps the root
    // for the pushed destination, so the bar disappears automatically.

    private var homeTab: some View {
        HomeCoordinatorView()
            .modifier(LegacyTabBarHost(selectedTab: $selectedTab, isHidden: isTabBarHidden))
    }

    private var exploreTab: some View {
        ExploreCoordinatorView()
            .modifier(LegacyTabBarHost(selectedTab: $selectedTab, isHidden: isTabBarHidden))
    }

    private var reportTab: some View {
        ReportCoordinatorView()
            .modifier(LegacyTabBarHost(selectedTab: $selectedTab, isHidden: isTabBarHidden))
            .overlay {
                if reportViewModel.isUpdatingTarget {
                    RetargetLoadingOverlay()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: reportViewModel.isUpdatingTarget)
    }
}

// MARK: - Legacy tab bar host
//
// Pins PillTabBar at the bottom safe-area inset of a tab's root view.
// No-op on iOS 26+ since the native TabView renders its own bar.
private struct LegacyTabBarHost: ViewModifier {
    @Binding var selectedTab: TabViewEnum
    var isHidden: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content.safeAreaInset(edge: .bottom, spacing: 0) {
                if !isHidden {
                    PillTabBar(selectedTab: $selectedTab)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isHidden)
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
                Image(tab.icon)
                    .font(.system(size: 20))
                    .foregroundStyle(
                        isActive
                            ? Color(hex: "3EA5EF") : Color(hex: "9DB2CE")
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
                            ? Color(hex: "3EA5EF") : Color(hex: "9DB2CE")
                    )
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}
