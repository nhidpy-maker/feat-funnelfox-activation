//
//  Dashboard.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

import Foundation

public enum LearningStatus: Sendable, Hashable {
    case starter
    case active
    case behind
    case offPace
}

public enum DashboardPeriod: String, Sendable, Hashable {
    case week
    case month
}

public nonisolated struct DashboardQualityScoreEntry: Sendable, Hashable {
    public let date: String      // "YYYY-MM-DD"
    public let avgScore: Double?    // nil = no lesson completed that day
}

public nonisolated struct DashboardLearningTimeEntry: Sendable, Hashable {
    public let label: String         // "Mon", "Tue", etc.
    public let date: String?         // "YYYY-MM-DD" (week mode); nil for month aggregates
    public let durationMinutes: Int
}

public nonisolated struct DashboardLearningTime: Sendable, Hashable {
    public let period: DashboardPeriod
    public let entries: [DashboardLearningTimeEntry]
    public let totalMinutes: Int
    public let avgMinutes: Int?
}

public nonisolated struct DashboardOverallScore: Sendable, Hashable {
    public let lScore: Double               // API returns float e.g. 18.38
    public let dims: [String: Double]       // API returns float values e.g. 6.3846
    public let weakestDim: String?
    public let strongestDim: String?
    public let trend: [String: String]?     // e.g. "+1.50", "-0.50"
    public let lastOverallFeedback: String?
    public let lastUpdatedAt: Date?
}

public nonisolated struct Dashboard: Sendable, Hashable {
    public let status: LearningStatus
    public let qualityScore: [DashboardQualityScoreEntry]
    public let learningTime: DashboardLearningTime
    public let overallScore: DashboardOverallScore?
}
