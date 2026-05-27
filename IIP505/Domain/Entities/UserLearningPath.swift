//
//  UserLearningPath.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

import Foundation

public nonisolated struct UserLearningPath: Sendable, Hashable {
    public let pace: String?
    public let target: String?
    public let lwRequired: Int?
    public let totalLessonsToTarget: Int?
}

public nonisolated struct UserOnboardingData: Sendable, Hashable {
    public let currentCEFR: String?
    public let targetCEFR: String?
    public let specificTarget: String?
    public let l1Language: String?
    public let topics: [String]
    public let deadlineWeeks: Int?
}
