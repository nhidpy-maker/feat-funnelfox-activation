import Foundation
#if canImport(Combine)
import Combine
#endif

/// Service phụ trách `/learning/*` + `/conversations` endpoints (cả non-stream + SSE).
public final class LearningService: @unchecked Sendable {

    private let http: HTTPClient
    private let encoder: JSONEncoder

    init(http: HTTPClient) {
        self.http = http
        self.encoder = JSONEncoder()
    }

    // MARK: - Stream session (SSE)

    /// Token đại diện cho 1 streaming session đang chạy. Gọi `.cancel()` để hủy.
    public final class StreamTask: @unchecked Sendable {
        private let task: Task<Void, Never>
        init(task: Task<Void, Never>) { self.task = task }
        public func cancel() { task.cancel() }
    }

    /// `POST /learning/session/:convId` SSE. Trả `AsyncThrowingStream` các event đã typed.
    ///
    /// Hủy stream: cancel `Task` chứa loop, hoặc gọi `.cancel()` trên `StreamTask` (closure API).
    public func streamSession(
        conversationId: String,
        turn: SessionTurnRequest = SessionTurnRequest()
    ) -> AsyncThrowingStream<LearningStreamEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let body = try encodeBody(turn)
                    let endpoint = Endpoint(
                        path: "learning/session/\(conversationId)",
                        method: .post,
                        body: body
                    )
                    let (bytes, _) = try await http.bytes(for: endpoint)
                    for try await event in LearningSSEParser.events(from: bytes) {
                        continuation.yield(event)
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: ApeError.cancelled)
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Closure-based wrapper quanh `streamSession`. Trả `StreamTask` để cancel.
    @discardableResult
    public func streamSession(
        conversationId: String,
        turn: SessionTurnRequest = SessionTurnRequest(),
        onEvent: @escaping @Sendable (LearningStreamEvent) -> Void,
        onComplete: @escaping @Sendable (Result<Void, Error>) -> Void
    ) -> StreamTask {
        let task = Task {
            do {
                for try await event in streamSession(conversationId: conversationId, turn: turn) {
                    onEvent(event)
                }
                onComplete(.success(()))
            } catch {
                onComplete(.failure(error))
            }
        }
        return StreamTask(task: task)
    }

    #if canImport(Combine)
    /// Combine Publisher quanh `streamSession`. Cancel subscription = cancel stream.
    public func streamSessionPublisher(
        conversationId: String,
        turn: SessionTurnRequest = SessionTurnRequest()
    ) -> AnyPublisher<LearningStreamEvent, Error> {
        let subject = PassthroughSubject<LearningStreamEvent, Error>()
        let task = Task {
            do {
                for try await event in streamSession(conversationId: conversationId, turn: turn) {
                    subject.send(event)
                }
                subject.send(completion: .finished)
            } catch {
                subject.send(completion: .failure(error))
            }
        }
        return subject
            .handleEvents(receiveCancel: { task.cancel() })
            .eraseToAnyPublisher()
    }
    #endif

    // MARK: - Onboarding + lessons

    /// `POST /learning/onboarding`. Response `data: null` — chỉ assert success.
    public func onboarding(_ request: OnboardingRequest) async throws {
        let body = try encodeBody(request)
        let endpoint = Endpoint(path: "learning/onboarding", method: .post, body: body)
        _ = try await http.sendRaw(endpoint)
    }

    /// `GET /learning/lessons`.
    public func listLessons() async throws -> [Lesson] {
        let endpoint = Endpoint(path: "learning/lessons", method: .get)
        let paginated: PaginatedData<Lesson> = try await http.sendUnwrapped(endpoint, decode: PaginatedData<Lesson>.self)
        return paginated.data
    }

    /// `GET /learning/lessons/:id`.
    public func lessonDetail(id: String) async throws -> LessonDetail {
        let endpoint = Endpoint(path: "learning/lessons/\(id)", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: LessonDetail.self)
    }

    /// `GET /learning/lessons/:lessonId/scores` — newest first.
    public func lessonScoreHistory(lessonId: String) async throws -> [LessonScoreHistoryItem] {
        let endpoint = Endpoint(path: "learning/lessons/\(lessonId)/scores", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: [LessonScoreHistoryItem].self)
    }

    // MARK: - Conversation

    /// `POST /conversations` — tạo 1 conversation gắn với lesson, trả `conversationId`.
    public func createConversation(lessonId: String) async throws -> String {
        let body = try encodeBody(CreateConversationRequest(lessonId: lessonId))
        let endpoint = Endpoint(path: "conversations", method: .post, body: body)
        let resp: CreateConversationResponse = try await http.sendUnwrapped(
            endpoint, decode: CreateConversationResponse.self
        )
        return resp.id
    }

    // MARK: - Quiz + scoring

    /// `POST /learning/session/:convId/quiz-eval`.
    public func quizEval(
        conversationId: String,
        request: QuizEvalRequest
    ) async throws -> QuizEvalResponse {
        let body = try encodeBody(request)
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/quiz-eval",
            method: .post, body: body
        )
        return try await http.sendUnwrapped(endpoint, decode: QuizEvalResponse.self)
    }

    /// `POST /learning/session/:convId/score` — finalize lesson; unlock lesson kế.
    public func scoreLesson(conversationId: String) async throws -> LessonScore {
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/score",
            method: .post
        )
        let wrapped: ScoreLessonResponse = try await http.sendUnwrapped(
            endpoint, decode: ScoreLessonResponse.self
        )
        return wrapped.lessonScore
    }

    /// `POST /learning/session/overall` — refresh overall profile (mỗi 3 lessons).
    public func scoreOverall() async throws -> OverallProfile {
        let endpoint = Endpoint(path: "learning/session/overall", method: .post)
        let wrapped: OverallProfileResponse = try await http.sendUnwrapped(
            endpoint, decode: OverallProfileResponse.self
        )
        return wrapped.overallProfile
    }

    /// `POST /learning/session/:convId/timeout`.
    public func sessionTimeout(
        conversationId: String,
        type: TimeoutType
    ) async throws -> TimeoutResponse {
        let body = try encodeBody(TimeoutRequest(type: type))
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/timeout",
            method: .post, body: body
        )
        return try await http.sendUnwrapped(endpoint, decode: TimeoutResponse.self)
    }

    // MARK: - Progress

    /// `GET /learning/progress`.
    public func progress() async throws -> Progress {
        let endpoint = Endpoint(path: "learning/progress", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: Progress.self)
    }

    /// `GET /learning/rolling-score?startDate=YYYY-MM-DD&endDate=YYYY-MM-DD`.
    /// Caller truyền `Date` — service format ISO date (YYYY-MM-DD, UTC).
    public func rollingScore(startDate: Date, endDate: Date) async throws -> RollingScore {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        let endpoint = Endpoint(
            path: "learning/rolling-score",
            method: .get,
            queryItems: [
                URLQueryItem(name: "startDate", value: formatter.string(from: startDate)),
                URLQueryItem(name: "endDate", value: formatter.string(from: endDate))
            ]
        )
        return try await http.sendUnwrapped(endpoint, decode: RollingScore.self)
    }

    // MARK: - Internal wrappers

    private func encodeBody<T: Encodable>(_ body: T) throws -> Data {
        do {
            return try encoder.encode(body)
        } catch {
            throw ApeError.encodingFailed(underlying: error)
        }
    }

    /// Wrapper phân trang: `{ data: [T], total, page, limit }`.
    /// Server trả `data` là object này thay vì array thẳng.
    private struct PaginatedData<T: Decodable>: Decodable {
        let data: [T]
        let total: Int
        let page: Int
        let limit: Int
    }

    /// Server bao `data` ngoài `lesson_score`.
    private struct ScoreLessonResponse: Decodable {
        let lessonScore: LessonScore
        private enum CodingKeys: String, CodingKey { case lessonScore = "lesson_score" }
    }

    /// Server bao `data` ngoài `overall_profile`.
    private struct OverallProfileResponse: Decodable {
        let overallProfile: OverallProfile
        private enum CodingKeys: String, CodingKey { case overallProfile = "overall_profile" }
    }
}
