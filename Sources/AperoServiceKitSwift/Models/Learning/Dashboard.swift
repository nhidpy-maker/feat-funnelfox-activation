import Foundation

/// Period grouping cho `GET /learning/dashboard`.
public enum DashboardPeriod: String, Codable, Sendable {
    case week, month
}

/// Tổng trạng thái học của user (dashboard `status` field).
///
/// Note: backend trả `"Off pace"` có space — raw value đã match.
public enum LearningStatus: String, Codable, Sendable {
    case starter = "Starter"
    case active = "Active"
    case behind = "Behind"
    case offPace = "Off pace"
}

/// 1 điểm trên biểu đồ quality score (1 entry / 1 ngày).
public struct DashboardQualityScorePoint: Codable, Sendable, Equatable {
    public let date: String
    /// Điểm trung bình ngày 0–100. `null` nếu ngày đó user chưa hoàn thành lesson nào.
    /// Server có thể trả số thập phân (vd `78.5`) nên SDK dùng `Double`.
    public let avgScore: Double?

    public init(date: String, avgScore: Double?) {
        self.date = date
        self.avgScore = avgScore
    }
}

/// 1 entry trên biểu đồ learning time.
///
/// Khi `period == .week`: dùng `date` (1 ngày).
/// Khi `period == .month`: dùng `startDate`/`endDate` (1 tuần trong tháng).
public struct DashboardLearningTimeEntry: Codable, Sendable, Equatable {
    public let label: String
    public let date: String?
    public let startDate: String?
    public let endDate: String?
    public let durationMinutes: Int

    public init(
        label: String,
        date: String? = nil,
        startDate: String? = nil,
        endDate: String? = nil,
        durationMinutes: Int
    ) {
        self.label = label
        self.date = date
        self.startDate = startDate
        self.endDate = endDate
        self.durationMinutes = durationMinutes
    }
}

/// Block learning time trong dashboard.
public struct DashboardLearningTime: Codable, Sendable, Equatable {
    public let period: DashboardPeriod
    public let entries: [DashboardLearningTimeEntry]
    public let totalMinutes: Int
    public let avgMinutes: Int?

    public init(
        period: DashboardPeriod,
        entries: [DashboardLearningTimeEntry],
        totalMinutes: Int,
        avgMinutes: Int?
    ) {
        self.period = period
        self.entries = entries
        self.totalMinutes = totalMinutes
        self.avgMinutes = avgMinutes
    }
}

/// Block overall score trong dashboard (`null` khi chưa đủ data).
///
/// `lScore` và `dims` dùng `Double` vì server có thể trả số thập phân (vd `76.5`).
public struct DashboardOverallScore: Codable, Sendable, Equatable {
    public let lScore: Double
    public let dims: [String: Double]
    public let weakestDim: String?
    public let strongestDim: String?
    public let trend: [String: String]?
    public let lastOverallFeedback: String?
    public let lastUpdatedAt: String?
    public let batchCount: Int?
    public let totalLessons: Int?

    public init(
        lScore: Double,
        dims: [String: Double],
        weakestDim: String?,
        strongestDim: String?,
        trend: [String: String]?,
        lastOverallFeedback: String?,
        lastUpdatedAt: String?,
        batchCount: Int?,
        totalLessons: Int?
    ) {
        self.lScore = lScore
        self.dims = dims
        self.weakestDim = weakestDim
        self.strongestDim = strongestDim
        self.trend = trend
        self.lastOverallFeedback = lastOverallFeedback
        self.lastUpdatedAt = lastUpdatedAt
        self.batchCount = batchCount
        self.totalLessons = totalLessons
    }

    private enum CodingKeys: String, CodingKey {
        case lScore = "LScore"
        case dims, weakestDim, strongestDim, trend
        case lastOverallFeedback, lastUpdatedAt
        case batchCount, totalLessons
    }
}

/// Response `GET /learning/dashboard` (API v2). Main home screen payload.
public struct Dashboard: Codable, Sendable, Equatable {
    public let status: LearningStatus
    public let qualityScore: [DashboardQualityScorePoint]
    public let learningTime: DashboardLearningTime
    public let overallScore: DashboardOverallScore?

    public init(
        status: LearningStatus,
        qualityScore: [DashboardQualityScorePoint],
        learningTime: DashboardLearningTime,
        overallScore: DashboardOverallScore?
    ) {
        self.status = status
        self.qualityScore = qualityScore
        self.learningTime = learningTime
        self.overallScore = overallScore
    }
}
