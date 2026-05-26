//
//  DashboardMapper.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated enum DashboardMapper {

    static func toDomain(_ dto: AperoServiceKitSwift.Dashboard) -> Dashboard {
        Dashboard(
            status: statusToDomain(dto.status),
            qualityScore: dto.qualityScore.map(qualityPointToDomain),
            learningTime: learningTimeToDomain(dto.learningTime),
            overallScore: dto.overallScore.map(overallScoreToDomain)
        )
    }

    private static func statusToDomain(_ dto: AperoServiceKitSwift.LearningStatus) -> LearningStatus {
        switch dto {
        case .starter: return .starter
        case .active:  return .active
        case .behind:  return .behind
        case .offPace: return .offPace
        }
    }

    private static func qualityPointToDomain(
        _ dto: AperoServiceKitSwift.DashboardQualityScorePoint
    ) -> DashboardQualityScoreEntry {
        DashboardQualityScoreEntry(date: dto.date, avgScore: dto.avgScore)
    }

    private static func learningTimeToDomain(
        _ dto: AperoServiceKitSwift.DashboardLearningTime
    ) -> DashboardLearningTime {
        DashboardLearningTime(
            period: dto.period == .week ? .week : .month,
            entries: dto.entries.map {
                DashboardLearningTimeEntry(
                    label: $0.label,
                    date: $0.date,
                    durationMinutes: $0.durationMinutes
                )
            },
            totalMinutes: dto.totalMinutes,
            avgMinutes: dto.avgMinutes
        )
    }

    private static func overallScoreToDomain(
        _ dto: AperoServiceKitSwift.DashboardOverallScore
    ) -> DashboardOverallScore {
        DashboardOverallScore(
            lScore: Double(dto.lScore),
            dims: dto.dims.mapValues { Double($0) },
            weakestDim: dto.weakestDim,
            strongestDim: dto.strongestDim,
            trend: dto.trend,
            lastOverallFeedback: dto.lastOverallFeedback,
            lastUpdatedAt: dto.lastUpdatedAt.flatMap(ISO8601.parse)
        )
    }
}
