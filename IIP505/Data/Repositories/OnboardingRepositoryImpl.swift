import Foundation
import AperoServiceKitSwift

nonisolated struct OnboardingRepositoryImpl: OnboardingRepository {
    private let sdk: ApeClient

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func submit(_ submission: OnboardingSubmission) async throws -> LearningPath {
        let request = OnboardingMapper.toSDKRequest(submission)
        let response = try await sdk.learning.onboarding(request)
        return OnboardingMapper.toDomain(response)
    }
}
