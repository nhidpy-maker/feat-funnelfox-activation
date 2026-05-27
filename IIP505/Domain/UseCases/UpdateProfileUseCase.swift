//
//  UpdateProfileUseCase.swift
//  IIP505
//

public nonisolated struct UpdateProfileUseCase: UseCase {
    public struct Input: Sendable {
        public let displayName: String?
        public let avatar: String?
        public let nativeLocale: String?
        public let timezone: String?
        public let email: String?

        public init(
            displayName: String? = nil,
            avatar: String? = nil,
            nativeLocale: String? = nil,
            timezone: String? = nil,
            email: String? = nil
        ) {
            self.displayName = displayName
            self.avatar = avatar
            self.nativeLocale = nativeLocale
            self.timezone = timezone
            self.email = email
        }
    }

    public typealias Output = User

    let repository: AuthRepository

    public init(repository: AuthRepository) {
        self.repository = repository
    }

    public func execute(_ input: Input) async throws -> User {
        try await repository.updateProfile(
            displayName:  input.displayName,
            avatar:       input.avatar,
            nativeLocale: input.nativeLocale,
            timezone:     input.timezone,
            email:        input.email
        )
    }
}
