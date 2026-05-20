import Foundation

// MARK: - Login

public struct LoginRequest: Codable, Sendable, Equatable {
    public let deviceId: String

    public init(deviceId: String) {
        self.deviceId = deviceId
    }
}

public struct LoginResponse: Codable, Sendable, Equatable {
    public let accessToken: String
    public let refreshToken: String
    public let user: User

    public init(accessToken: String, refreshToken: String, user: User) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.user = user
    }
}

// MARK: - Refresh

public struct RefreshResponse: Codable, Sendable, Equatable {
    public let accessToken: String
    public let refreshToken: String

    public init(accessToken: String, refreshToken: String) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
}

// MARK: - User

/// User trả về từ `/auth/login` và `/auth/me`.
public struct User: Codable, Sendable, Equatable {
    public let id: String
    public let deviceId: String
    public let displayName: String?
    public let nativeLocale: String?
    public let targetLanguageId: String?
    public let currentLevelId: String?
    public let onboardingCompletedAt: String?
    public let isActive: Bool
    public let createdAt: String

    public init(
        id: String,
        deviceId: String,
        displayName: String?,
        nativeLocale: String?,
        targetLanguageId: String?,
        currentLevelId: String?,
        onboardingCompletedAt: String?,
        isActive: Bool,
        createdAt: String
    ) {
        self.id = id
        self.deviceId = deviceId
        self.displayName = displayName
        self.nativeLocale = nativeLocale
        self.targetLanguageId = targetLanguageId
        self.currentLevelId = currentLevelId
        self.onboardingCompletedAt = onboardingCompletedAt
        self.isActive = isActive
        self.createdAt = createdAt
    }
}
