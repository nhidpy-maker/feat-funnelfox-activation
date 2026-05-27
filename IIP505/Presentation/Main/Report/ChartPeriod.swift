import Foundation

/// Presentation-layer period filter for the report charts.
/// Maps to `GetDashboardInput` parameters.
enum ChartPeriod: String, CaseIterable, Identifiable {
    case week  = "This week"
    case month = "This month"

    var id: String { rawValue }

    /// Days parameter passed to the API.
    var days: Int {
        switch self {
        case .week:  return 7
        case .month: return 30
        }
    }

    /// Period string passed to the API.
    var apiPeriod: DashboardPeriod {
        switch self {
        case .week:  return .week
        case .month: return .month
        }
    }

    /// Label shown inside the chart's period button (e.g. "Last 7 days").
    var chartPeriodLabel: String {
        switch self {
        case .week:  return "Last 7 days"
        case .month: return "Last 30 days"
        }
    }
}
