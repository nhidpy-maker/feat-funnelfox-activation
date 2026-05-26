import Foundation

// MARK: - Explore Context

/// 1 context trong tab Explore (Work, Daily Life, Travel, ...).
///
/// Trả bởi `GET /v1/explore/contexts`. `progressPercent` tính trên toàn bộ
/// `ExploreCompletion` của user trong context này (0–100, làm tròn).
public struct ExploreContext: Codable, Sendable, Equatable {
    public let id: String
    public let slug: String
    public let name: String
    public let order: Int
    public let thumbnailUrl: String?
    public let topicCount: Int
    public let progressPercent: Int

    public init(
        id: String,
        slug: String,
        name: String,
        order: Int,
        thumbnailUrl: String?,
        topicCount: Int,
        progressPercent: Int
    ) {
        self.id = id
        self.slug = slug
        self.name = name
        self.order = order
        self.thumbnailUrl = thumbnailUrl
        self.topicCount = topicCount
        self.progressPercent = progressPercent
    }
}

// MARK: - Explore Topic + Scenario

/// 1 topic trong context (vd "HR & Recruitment" thuộc "Work").
///
/// Trả bởi `GET /v1/explore/contexts/:contextId/topics`.
public struct ExploreTopic: Codable, Sendable, Equatable {
    public let id: String
    public let slug: String
    public let name: String
    public let order: Int
    public let progressPercent: Int
    public let scenarios: [ExploreScenario]

    public init(
        id: String,
        slug: String,
        name: String,
        order: Int,
        progressPercent: Int,
        scenarios: [ExploreScenario]
    ) {
        self.id = id
        self.slug = slug
        self.name = name
        self.order = order
        self.progressPercent = progressPercent
        self.scenarios = scenarios
    }
}

/// 1 scenario trong topic — user chọn level rồi học.
///
/// `availableLessons` là 1 lesson cho mỗi CEFR level từ A1→C2 (server pre-seed).
/// `state` giúp UI hiển thị nút phù hợp (Start / Resume / Start over).
public struct ExploreScenario: Codable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let description: String?
    public let backgroundImg: String?
    public let completedCount: Int
    public let totalCount: Int
    public let progressPercent: Int
    public let state: ExploreScenarioState
    public let availableLessons: [ExploreAvailableLesson]

    public init(
        id: String,
        title: String,
        description: String?,
        backgroundImg: String?,
        completedCount: Int,
        totalCount: Int,
        progressPercent: Int,
        state: ExploreScenarioState,
        availableLessons: [ExploreAvailableLesson]
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.backgroundImg = backgroundImg
        self.completedCount = completedCount
        self.totalCount = totalCount
        self.progressPercent = progressPercent
        self.state = state
        self.availableLessons = availableLessons
    }
}

/// 1 lesson available trong scenario, gắn với 1 CEFR level.
///
/// `done: true` không block replay — user vẫn có thể chọn lại level đã học.
/// `recommended: true` ở 1 level duy nhất — UI nên highlight.
public struct ExploreAvailableLesson: Codable, Sendable, Equatable {
    public let lessonId: String
    public let cefr: CEFRLevel
    public let cefrOrder: Int
    public let done: Bool
    public let recommended: Bool

    public init(
        lessonId: String,
        cefr: CEFRLevel,
        cefrOrder: Int,
        done: Bool,
        recommended: Bool
    ) {
        self.lessonId = lessonId
        self.cefr = cefr
        self.cefrOrder = cefrOrder
        self.done = done
        self.recommended = recommended
    }
}

/// Trạng thái scenario phục vụ UI button.
///
/// - `start` — chưa học bài nào (`completedCount == 0`).
/// - `resume` — đang học dở (`0 < completedCount < totalCount`).
/// - `startOver` — đã hoàn thành tất cả level (`completedCount == totalCount`).
public enum ExploreScenarioState: String, Codable, Sendable, Equatable {
    case start
    case resume
    case startOver = "start_over"
}

// MARK: - Reset Scenario

/// Response cho `POST /v1/explore/scenarios/:scenarioId/reset`.
public struct ExploreResetResponse: Codable, Sendable, Equatable {
    public let success: Bool

    public init(success: Bool) {
        self.success = success
    }
}
