import Foundation
import AperoServiceKitSwift
import os

nonisolated struct OnboardingRepositoryImpl: OnboardingRepository {

    // MARK: - Temporary bypass
    //
    // TODO: remove once backend onboarding endpoint is stable.
    // Flip this to `false` to re-enable the real `POST /v1/learning/onboarding`
    // call. While `true`, `submit(_:)` short-circuits and returns a synthetic
    // `LearningPath` built from the user's own answers — enough for the
    // finalize screen to render and the app to advance into the main stage.
    private static let bypassOnboardingAPI: Bool = true

    /// Artificial latency so the loading screen doesn't snap from "submitting"
    /// to "completed" in a single frame. The view's `loadingSpec.minDurationMs`
    /// floor still applies on top of this.
    private static let bypassFakeLatencyMs: Int = 800

    private let sdk: ApeClient

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func submit(_ submission: OnboardingSubmission) async throws -> LearningPath {
        if Self.bypassOnboardingAPI {
            AppLogger.network.warning(
                "Onboarding API bypassed — returning synthetic LearningPath. Flip OnboardingRepositoryImpl.bypassOnboardingAPI to false to re-enable the real call."
            )
            try? await Task.sleep(for: .milliseconds(Self.bypassFakeLatencyMs))
            return Self.makeBypassLearningPath(from: submission)
        }

        let request = OnboardingMapper.toSDKRequest(submission)
        let response = try await sdk.learning.onboarding(request)
        return OnboardingMapper.toDomain(response)
    }

    // MARK: - Synthetic response builder

    private static func makeBypassLearningPath(from s: OnboardingSubmission) -> LearningPath {
        let user = LearningPathUser(
            name: s.userName,
            currentCefr: s.currentCEFR.rawValue,
            targetCefr: s.targetCEFR?.rawValue,
            goal: s.specificTarget,
            deadline: s.deadlineWeeks.map { "\($0) weeks" },
            deadlineWeeks: s.deadlineWeeks,
            l1Language: s.l1Language,
            targetLanguage: s.targetLanguage,
            studyDaysPerWeek: s.studyDaysPerWeek,
            lwRequired: s.lessonsPerWeek ?? 3
        )

        return LearningPath(
            user: user,
            totalLessonsToTarget: 30,
            totalLessonsJourney: 150,
            lwRequired: s.lessonsPerWeek ?? 3,
            lessonsPerDay: 1,
            selectedContexts: s.topics ?? [],
            pace: "normal",
            levelDistribution: [:],
            lessons: [],
            checkpoints: [],
            first3Details: []
        )
    }
}
