// EnglishTutor/Onboarding/Analytics/OnboardingAnalytics.swift
import Foundation

/// Injection seam so XCTest doesn't pull FirebaseAnalytics into the test bundle.
protocol OnboardingAnalyticsLogger {
    func log(name: String, params: [String: Any])
}

/// Production logger — wired to Firebase Analytics in the final integration task.
/// Until then it just NSLogs, so dev builds without Firebase still print events.
struct PrintAnalyticsLogger: OnboardingAnalyticsLogger {
    func log(name: String, params: [String: Any]) {
        NSLog("[OnboardingAnalytics] %@ %@", name, "\(params)")
    }
}

struct OnboardingAnalytics {
    private let logger: OnboardingAnalyticsLogger

    init(logger: OnboardingAnalyticsLogger = PrintAnalyticsLogger()) {
        self.logger = logger
    }

    func flowAssigned(flowId: String, isSticky: Bool) {
        logger.log(name: "onboarding_flow_assigned",
                   params: ["flow_id": flowId, "is_sticky": isSticky])
    }

    func screenView(flowId: String, screenId: String, screenType: String, screenIndex: Int) {
        logger.log(name: "onboarding_screen_view",
                   params: ["flow_id": flowId, "screen_id": screenId,
                            "screen_type": screenType, "screen_index": screenIndex])
    }

    func questionAnswered(flowId: String, fieldKey: String, answerKind: String) {
        logger.log(name: "onboarding_question_answered",
                   params: ["flow_id": flowId, "field_key": fieldKey, "answer_kind": answerKind])
    }

    func paywallShown(flowId: String, paywallId: String, offeringId: String, isStub: Bool) {
        logger.log(name: "onboarding_paywall_shown",
                   params: ["flow_id": flowId, "paywall_id": paywallId,
                            "offering_id": offeringId, "is_stub": isStub])
    }

    func paywallPurchase(flowId: String, paywallId: String, productId: String) {
        logger.log(name: "onboarding_paywall_purchase",
                   params: ["flow_id": flowId, "paywall_id": paywallId, "product_id": productId])
    }

    func paywallDismissed(flowId: String, paywallId: String, hadPurchase: Bool) {
        logger.log(name: "onboarding_paywall_dismissed",
                   params: ["flow_id": flowId, "paywall_id": paywallId, "had_purchase": hadPurchase])
    }

    func completed(flowId: String, durationSeconds: Int, screensSeen: Int) {
        logger.log(name: "onboarding_completed",
                   params: ["flow_id": flowId, "duration_seconds": durationSeconds, "screens_seen": screensSeen])
    }

    /// Per spec §6, fired for every screen the user mounts. Pairs 1:1 with
    /// `onboarding_screen_view`. `next_action` distinguishes the four ways a
    /// screen can be left.
    enum NextAction: String {
        case advance    = "advance"
        case back       = "back"
        case background = "background"
        case kill       = "kill"
    }

    func screenExit(flowId: String, screenId: String, screenIndex: Int,
                    dwellMs: Int, nextAction: NextAction) {
        logger.log(name: "onboarding_screen_exit",
                   params: ["flow_id": flowId,
                            "screen_id": screenId,
                            "screen_index": screenIndex,
                            "dwell_ms": dwellMs,
                            "next_action": nextAction.rawValue])
    }
}
