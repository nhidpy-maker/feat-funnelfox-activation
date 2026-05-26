import Foundation

/// Service phụ trách `/explore/*` endpoints (§11 của spec v2).
///
/// Explore là flow song song với Learning Path: user duyệt context → topic → scenario,
/// chọn 1 `availableLessons[k].lessonId`, rồi gọi `LearningService.createConversation`
/// với `source: .explore` để vào pipeline session/quiz/score y hệt LP.
public actor ExploreService {

    private let http: HTTPClient

    init(http: HTTPClient) {
        self.http = http
    }

    /// `GET /v1/explore/contexts` — list tất cả context của tab Explore.
    ///
    /// Throws `400` (`ERR100`) nếu user chưa set `targetLanguageId`.
    public func listContexts() async throws -> [ExploreContext] {
        let endpoint = Endpoint(path: "explore/contexts", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: [ExploreContext].self)
    }

    /// `GET /v1/explore/contexts/:contextId/topics?level=` — topics + scenarios trong context.
    ///
    /// - Parameter level: nếu truyền, filter `availableLessons` chỉ giữ entry đúng level đó.
    ///   Giá trị không hợp lệ → server trả `400`. `A0` không được spec hỗ trợ ở Explore.
    public func listTopics(
        contextId: String,
        level: CEFRLevel? = nil
    ) async throws -> [ExploreTopic] {
        var query: [URLQueryItem] = []
        if let level {
            query.append(URLQueryItem(name: "level", value: level.rawValue))
        }
        let endpoint = Endpoint(
            path: "explore/contexts/\(contextId)/topics",
            method: .get,
            queryItems: query
        )
        return try await http.sendUnwrapped(endpoint, decode: [ExploreTopic].self)
    }

    /// `POST /v1/explore/scenarios/:scenarioId/reset` — reset progress của 1 scenario.
    ///
    /// Lỗi thường gặp:
    /// - `404 ERR24` — `scenarioId` không tồn tại.
    /// - `400` — đang có session chưa hoàn thành thuộc scenario này.
    public func resetScenario(scenarioId: String) async throws -> ExploreResetResponse {
        let endpoint = Endpoint(
            path: "explore/scenarios/\(scenarioId)/reset",
            method: .post
        )
        return try await http.sendUnwrapped(endpoint, decode: ExploreResetResponse.self)
    }
}
