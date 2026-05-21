import Foundation

/// Response `GET /learning/lesson-stats` (API v2 — đổi tên từ `/learning/progress` v1).
///
/// Aggregate counts cho current learning path: dùng cho progress bar và level display.
public struct LessonStats: Codable, Sendable, Equatable {
    public let totalLessons: Int
    public let completedLessons: Int
    public let availableLessons: Int
    public let lockedLessons: Int
    public let progressPercent: Int
    public let currentLevel: LevelInfo?

    public init(
        totalLessons: Int, completedLessons: Int,
        availableLessons: Int, lockedLessons: Int,
        progressPercent: Int, currentLevel: LevelInfo?
    ) {
        self.totalLessons = totalLessons
        self.completedLessons = completedLessons
        self.availableLessons = availableLessons
        self.lockedLessons = lockedLessons
        self.progressPercent = progressPercent
        self.currentLevel = currentLevel
    }
}
