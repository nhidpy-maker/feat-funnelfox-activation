import Foundation
import os

/// Independent data holder for the Weekly Activity bar chart.
/// Owns its own period selection and dashboard API call.
@MainActor
@Observable
final class WeeklyChartHolder {
    private let useCase: GetDashboardUseCase

    private(set) var period: ChartPeriod = .week
    private(set) var data: WeeklyBarChartData = .preview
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
            data = Self.map(learningTime: dashboard.learningTime)
        } catch {
            AppLogger.app.error("WeeklyChartHolder load failed: \(error)")
        }
    }

    func selectPeriod(_ newPeriod: ChartPeriod) async {
        guard newPeriod != period else { return }
        period = newPeriod
        await load()
    }

    private static func map(learningTime time: DashboardLearningTime) -> WeeklyBarChartData {
        guard !time.entries.isEmpty else { return .preview }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayStr = formatter.string(from: Date())

        let maxMins = max(time.entries.map(\.durationMinutes).max() ?? 0, 60)
        let bars: [WeeklyBarChartData.DayBar] = time.entries.map { entry in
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
            selectedDayId: time.entries.first(where: { $0.date == todayStr })?.label
        )
    }
}
