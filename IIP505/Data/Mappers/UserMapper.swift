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
            displayName: dto.displayName,
            onboardingCompletedAt: dto.onboardingCompletedAt.flatMap(ISO8601.parse),
            isActive: dto.isActive,
            createdAt: ISO8601.parse(dto.createdAt) ?? Date(timeIntervalSince1970: 0)
        )
    }

    static func toWeeklyTarget(_ dto: AperoServiceKitSwift.User) -> WeeklyTarget {
        WeeklyTarget(
            goal: dto.learningPath?.target ?? "",
            targetPerWeek: dto.learningPath?.lwRequired ?? dto.lwRequired ?? 0,
            completedThisWeek: dto.weeklyLessonsCompleted ?? 0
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
