//
//  User.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation

public nonisolated struct User: Identifiable, Sendable, Hashable {
    // Present in all responses
    public let id: String
    public let deviceId: String
    public let isActive: Bool
    public let createdAt: Date

    // Nullable in all responses
    public let displayName: String?
    public let age: Int?
    public let nativeLocale: String?

    // Login + GET /auth/me (absent in PATCH /auth/me)
    public let targetLanguageId: String?
    public let currentLevelId: String?
    public let onboardingCompletedAt: Date?

    // PATCH /auth/me + GET /auth/me (absent in Login)
    public let email: String?
    public let avatar: String?
    public let timezone: String?
    public let updatedAt: Date?

    // GET /auth/me only
    public let lwRequired: Int?
    public let weeklyLessonsCompleted: Int?
    public let learningPath: UserLearningPath?
    public let onboardingData: UserOnboardingData?

    public init(
        id: String,
        deviceId: String,
        isActive: Bool,
        createdAt: Date,
        displayName: String? = nil,
        age: Int? = nil,
        nativeLocale: String? = nil,
        targetLanguageId: String? = nil,
        currentLevelId: String? = nil,
        onboardingCompletedAt: Date? = nil,
        email: String? = nil,
        avatar: String? = nil,
        timezone: String? = nil,
        updatedAt: Date? = nil,
        lwRequired: Int? = nil,
        weeklyLessonsCompleted: Int? = nil,
        learningPath: UserLearningPath? = nil,
        onboardingData: UserOnboardingData? = nil
    ) {
        self.id = id
        self.deviceId = deviceId
        self.isActive = isActive
        self.createdAt = createdAt
        self.displayName = displayName
        self.age = age
        self.nativeLocale = nativeLocale
        self.targetLanguageId = targetLanguageId
        self.currentLevelId = currentLevelId
        self.onboardingCompletedAt = onboardingCompletedAt
        self.email = email
        self.avatar = avatar
        self.timezone = timezone
        self.updatedAt = updatedAt
        self.lwRequired = lwRequired
        self.weeklyLessonsCompleted = weeklyLessonsCompleted
        self.learningPath = learningPath
        self.onboardingData = onboardingData
    }
}
