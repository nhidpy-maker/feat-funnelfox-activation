import Foundation
import SwiftUI
import os

/// Independent data holder for the Quality Score chart.
/// Owns its own period selection and dashboard API call.
@MainActor
@Observable
final class QualityChartHolder {
    private let useCase: GetDashboardUseCase

    private(set) var period: ChartPeriod = .week
    private(set) var data: QualityScoreChartData = .preview
    private(set) var isLoading: Bool = false

    init(useCase: GetDashboardUseCase) {
        self.useCase = useCase
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let dashboard = try await useCase.execute(
                .init(days: period.days, period: period.apiPeriod)
            )
            data = Self.map(dashboard: dashboard, period: period)
        } catch {
            AppLogger.app.error("QualityChartHolder load failed: \(error)")
        }
    }

    func selectPeriod(_ newPeriod: ChartPeriod) async {
        guard newPeriod != period else { return }
        period = newPeriod
        await load()
    }

    private static func map(dashboard: Dashboard, period: ChartPeriod) -> QualityScoreChartData {
        let points = dashboard.qualityScore
            .compactMap(\.avgScore)
            .enumerated()
            .map { QualityScorePoint(day: $0.offset + 1, score: Double($0.element)) }
        guard !points.isEmpty else { return .preview }
        return QualityScoreChartData(
            title: "Quality Score",
            periodLabel: period.chartPeriodLabel,
            points: points,
            legendItems: [.init(title: "Your score", color: Color(hex: "#3ea5ef"))]
        )
    }
}
