//
//  UserMapper.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated enum UserMapper {

    static func toDomain(_ dto: AperoServiceKitSwift.User) -> User {
        User(
            id: dto.id,
            deviceId: dto.deviceId,
            isActive: dto.isActive,
            createdAt: ISO8601.parse(dto.createdAt) ?? Date(timeIntervalSince1970: 0),
            displayName: dto.displayName,
            nativeLocale: dto.nativeLocale,
            targetLanguageId: dto.targetLanguageId,
            currentLevelId: dto.currentLevelId,
            onboardingCompletedAt: dto.onboardingCompletedAt.flatMap(ISO8601.parse),
            email: dto.email,
            avatar: dto.avatar,
            timezone: dto.timezone,
            updatedAt: dto.updatedAt.flatMap(ISO8601.parse),
            lwRequired: dto.lwRequired,
            weeklyLessonsCompleted: dto.weeklyLessonsCompleted,
            learningPath: dto.learningPath.map(learningPathToDomain),
            onboardingData: dto.onboardingData.map(onboardingDataToDomain)
        )
    }

    static func toWeeklyTarget(_ dto: AperoServiceKitSwift.User) -> WeeklyTarget {
        WeeklyTarget(
            goal: dto.learningPath?.target ?? "",
            targetPerWeek: dto.learningPath?.lwRequired ?? dto.lwRequired ?? 0,
            completedThisWeek: dto.weeklyLessonsCompleted ?? 0
        )
    }

    private static func learningPathToDomain(_ dto: AperoServiceKitSwift.UserLearningPath) -> UserLearningPath {
        UserLearningPath(
            pace: dto.pace,
            target: dto.target,
            lwRequired: dto.lwRequired,
            totalLessonsToTarget: dto.totalLessonsToTarget
        )
    }

    private static func onboardingDataToDomain(_ dto: AperoServiceKitSwift.OnboardingData) -> UserOnboardingData {
        UserOnboardingData(
            currentCEFR: dto.currentCEFR,
            targetCEFR: dto.targetCEFR,
            specificTarget: dto.specificTarget,
            l1Language: dto.l1Language,
            topics: dto.topics ?? [],
            deadlineWeeks: dto.deadlineWeeks
        )
    }
}

nonisolated enum ISO8601 {
    private static let withFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let withoutFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func parse(_ string: String) -> Date? {
        withFractional.date(from: string) ?? withoutFractional.date(from: string)
    }
}
