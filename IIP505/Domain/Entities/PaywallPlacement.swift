import Foundation

public enum PaywallPlacement: String, CaseIterable, Sendable, Identifiable {
    case onboardingPaywall201 = "onboarding_paywall_201"
    case onboardingPaywall202 = "onboarding_paywall_202"
    case settings = "settings"
    case lessonHomeClick = "lesson_home_click"
    case lessonExploreClick = "lesson_explore_click"
    case bannerReportClick = "banner_report_click"
    case retargetReportClick = "retarget_report_click"

    public var id: String { rawValue }
}
