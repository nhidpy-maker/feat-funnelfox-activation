import Foundation

public protocol OnboardingRepository: Sendable {
    func submit(_ submission: OnboardingSubmission) async throws -> LearningPath
}
