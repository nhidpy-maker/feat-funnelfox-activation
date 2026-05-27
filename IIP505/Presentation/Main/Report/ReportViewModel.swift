//
//  ReportViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation
import SwiftUI
import os

@MainActor
@Observable
final class ReportViewModel: BaseViewModel {

    private let getDashboardUseCase: GetDashboardUseCase
    private let getCurrentUserUseCase: GetCurrentUserUseCase
    private let reTargetUseCase: ReTargetUseCase

    private(set) var user: User?
    private(set) var dashboard: Dashboard?
    private(set) var isUpdatingTarget = false
    private(set) var updateTargetError: String?

    init(
        getDashboardUseCase: GetDashboardUseCase,
        getCurrentUserUseCase: GetCurrentUserUseCase,
        reTargetUseCase: ReTargetUseCase
    ) {
        self.getDashboardUseCase   = getDashboardUseCase
        self.getCurrentUserUseCase = getCurrentUserUseCase
        self.reTargetUseCase       = reTargetUseCase
    }

    func loadReport() async {
        async let d = getDashboardUseCase.execute(.init())
        async let u = getCurrentUserUseCase.execute(())
        do {
            let (dash, usr) = try await (d, u)
            dashboard = dash
            user = usr
        } catch {
            AppLogger.app.error("Report load failed: \(error)")
        }
    }

    func updateTarget(goal: String, targetCEFR: String, deadlineWeeks: Int) async {
        guard let currentUser = user else { return }
        isUpdatingTarget = true
        defer { isUpdatingTarget = false }
        do {
            try await reTargetUseCase.execute(.init(
                specificTarget: goal.isEmpty       ? nil : goal,
                targetCEFR:     targetCEFR.isEmpty ? nil : targetCEFR,
                deadlineWeeks:  deadlineWeeks == 0 ? nil : deadlineWeeks,
                user: currentUser
            ))
            user = try await getCurrentUserUseCase.execute(())
        } catch {
            AppLogger.app.error("updateTarget failed: \(error)")
            updateTargetError = "Failed to update your target. Please try again."
        }
    }

    func clearUpdateTargetError() {
        updateTargetError = nil
    }

    // MARK: - Presentation-ready computed props

    var lScore: Int { Int((dashboard?.overallScore?.lScore ?? 0).rounded()) }

    var cardType: CardType {
        switch dashboard?.status {
        case .active: return .active
        case .behind: return .behind
        case .offPace: return .offPace
        default: return .starter
        }
    }

    var skills: [SkillProgress] {
        guard let dims = dashboard?.overallScore?.dims, !dims.isEmpty else {
            return []
        }
        return dims.toSkillProgress()
    }

    var qualityChartData: QualityScoreChartData {
        guard let entries = dashboard?.qualityScore else { return .preview }
        let points =
            entries
            .compactMap(\.avgScore)
            .enumerated()
            .map {
                QualityScorePoint(day: $0.offset + 1, score: Double($0.element))
            }
        guard !points.isEmpty else { return .preview }
        return QualityScoreChartData(
            title: "Quality Score",
            periodLabel: "Last 30 days",
            points: points,
            legendItems: [
                .init(title: "Your score", color: Color(hex: "#3ea5ef"))
            ]
        )
    }

    var weeklyChartData: WeeklyBarChartData {
        guard let time = dashboard?.learningTime, !time.entries.isEmpty else {
            return .preview
        }
        let todayStr: String = {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd"
            return f.string(from: Date())
        }()
        let maxMins = max(time.entries.map(\.durationMinutes).max() ?? 0, 60)
        let bars = time.entries.map { entry -> WeeklyBarChartData.DayBar in
            let style: WeeklyBarChartData.BarStyle
            if entry.date == todayStr {
                style = .highlight
            } else if entry.durationMinutes == 0 {
                style = .empty
            } else {
                style = .normal
            }
            return .init(
                id: entry.label,
                label: entry.label,
                minutes: entry.durationMinutes,
                style: style
            )
        }
        return WeeklyBarChartData(
            bars: bars,
            maxMinutes: maxMins,
            selectedDayId: time.entries.first(where: { $0.date == todayStr })?
                .label
        )
    }
}

// MARK: - Dims → SkillProgress

private extension Dictionary where Key == String, Value == Double {
    func toSkillProgress() -> [SkillProgress] {
        let order: [(String, String, Color)] = [
            ("D1", "Pronunciation",   Color(hex: "9272F2")),
            ("D2", "Fluency",         Color(hex: "F46906")),
            ("D3", "Grammar",         Color(hex: "18CFD6")),
            ("D4", "Vocabulary",      Color(hex: "F66BA7")),
            ("D5", "Task Completion", Color(hex: "42CE0F")),
            ("D6", "Register",        Color(hex: "F66BF4")),
        ]
        return order.compactMap { dim, name, color in
            self[dim].map { SkillProgress(name: name, value: $0, color: color) }
        }
    }
}
