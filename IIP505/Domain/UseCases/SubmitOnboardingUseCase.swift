import Foundation

public nonisolated struct SubmitOnboardingUseCase: UseCase {
    let repository: OnboardingRepository

    public init(repository: OnboardingRepository) {
        self.repository = repository
    }

    public func execute(_ input: OnboardingSubmission) async throws -> LearningPath {
        try await repository.submit(input)
    }
}
