//
//  WeeklyTarget.swift
//  IIP505
//
//  Created by Dux Nham on 25/5/26.
//

import Foundation

public nonisolated struct WeeklyTarget: Sendable, Hashable {
    public let goal: String
    public let targetPerWeek: Int
    public let completedThisWeek: Int

    public init(goal: String, targetPerWeek: Int, completedThisWeek: Int) {
        self.goal = goal
        self.targetPerWeek = targetPerWeek
        self.completedThisWeek = completedThisWeek
    }
}
