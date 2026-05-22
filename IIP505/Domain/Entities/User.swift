//
//  User.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation

public nonisolated struct User: Identifiable, Sendable, Hashable {
    public let id: String
    public let deviceId: String
    public let displayName: String?
    public let onboardingCompletedAt: Date?
    public let isActive: Bool
    public let createdAt: Date

    public init(
        id: String,
        deviceId: String,
        displayName: String?,
        onboardingCompletedAt: Date?,
        isActive: Bool,
        createdAt: Date
    ) {
        self.id = id
        self.deviceId = deviceId
        self.displayName = displayName
        self.onboardingCompletedAt = onboardingCompletedAt
        self.isActive = isActive
        self.createdAt = createdAt
    }
}
