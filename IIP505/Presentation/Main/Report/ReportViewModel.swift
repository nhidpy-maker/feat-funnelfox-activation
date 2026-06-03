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

    // Dashboard / skills section load state
    private(set) var isDashboardLoading = false
    private(set) var dashboardError: String?

    // Each chart owns its period state and API lifecycle
    let qualityChartHolder: QualityChartHolder
    let weeklyChartHolder:  WeeklyChartHolder

    init(
        getDashboardUseCase: GetDashboardUseCase,
        getCurrentUserUseCase: GetCurrentUserUseCase,
        reTargetUseCase: ReTargetUseCase
    ) {
        self.getDashboardUseCase   = getDashboardUseCase
        self.getCurrentUserUseCase = getCurrentUserUseCase
        self.reTargetUseCase       = reTargetUseCase
        self.qualityChartHolder    = QualityChartHolder(useCase: getDashboardUseCase)
        self.weeklyChartHolder     = WeeklyChartHolder(useCase: getDashboardUseCase)
    }

    func loadReport() async {
        // Overview stats (lScore / skills / cardType) use a single default dashboard call
        isDashboardLoading = true
        dashboardError = nil
        do {
            async let dash = getDashboardUseCase.execute(.init())
            async let usr  = getCurrentUserUseCase.execute(())
            let (d, u) = try await (dash, usr)
            dashboard = d
            user = u
        } catch {
            AppLogger.app.error("Report load failed: \(error)")
            dashboardError = error.localizedDescription
        }
        isDashboardLoading = false
        // Both chart holders load concurrently, each defaulting to week / 7 days
        async let qLoad: Void = qualityChartHolder.load()
        async let wLoad: Void = weeklyChartHolder.load()
        await qLoad
        await wLoad
    }

    func clearDashboardError() {
        dashboardError = nil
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
