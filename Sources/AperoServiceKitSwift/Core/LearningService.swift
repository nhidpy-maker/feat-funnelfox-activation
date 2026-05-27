import Foundation
#if canImport(Combine)
import Combine
#endif

/// Page wrapper cho `GET /learning/lessons` (API v2).
///
/// Server bao `data: { data: [Lesson], total, page, limit }`. SDK expose
/// nguyên block để caller có thể biết tổng số lesson và cursor pagination.
public struct PaginatedLessons: Codable, Sendable, Equatable {
    public let data: [Lesson]
    public let total: Int
    public let page: Int
    public let limit: Int

    public init(data: [Lesson], total: Int, page: Int, limit: Int) {
        self.data = data
        self.total = total
        self.page = page
        self.limit = limit
    }
}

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

    /// `POST /learning/onboarding` (API v2).
    ///
    /// Response trả full learning path do AI engine sinh ra (user profile, lessons,
    /// checkpoints, `first3Details` với vocab/phrases/missions cho 3 lesson đầu).
    public func onboarding(_ request: OnboardingRequest) async throws -> OnboardingResponse {
        let body = try encodeBody(request)
        let endpoint = Endpoint(path: "learning/onboarding", method: .post, body: body)
        return try await http.sendUnwrapped(endpoint, decode: OnboardingResponse.self)
    }

    /// `GET /learning/lessons?page=&limit=` (API v2, paginated).
    ///
    /// Trả full block `{ data, total, page, limit }` — caller dùng `total` để biết
    /// đã đến cuối list chưa.
    public func listLessons(page: Int = 1, limit: Int = 10) async throws -> PaginatedLessons {
        let endpoint = Endpoint(
            path: "learning/lessons",
            method: .get,
            queryItems: [
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "limit", value: String(limit))
            ]
        )
        return try await http.sendUnwrapped(endpoint, decode: PaginatedLessons.self)
    }

    /// `GET /learning/lessons/:id`.
    ///
    /// Lưu ý flow v2: trước khi `streamSession` kết thúc, `questions` rỗng;
    /// sau khi SSE phát `stream_end` với `isFinished: true`, gọi lại sẽ thấy `questions` populate.
    ///
    /// - Parameter source: truyền `.explore` cho Explore flow (§5.3 / §11) để bypass LP
    ///   lock check. Thiếu param này sẽ nhận `403 ERR107` nếu lesson đang LOCKED trong LP.
    public func lessonDetail(id: String, source: LessonSource? = nil) async throws -> LessonDetail {
        var query: [URLQueryItem] = []
        if let source {
            query.append(URLQueryItem(name: "source", value: source.rawValue))
        }
        let endpoint = Endpoint(path: "learning/lessons/\(id)", method: .get, queryItems: query)
        return try await http.sendUnwrapped(endpoint, decode: LessonDetail.self)
    }

    /// `GET /learning/lessons/:lessonId/scores` — newest first.
    public func lessonScoreHistory(lessonId: String) async throws -> [LessonScoreHistoryItem] {
        let endpoint = Endpoint(path: "learning/lessons/\(lessonId)/scores", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: [LessonScoreHistoryItem].self)
    }

    /// `GET /learning/current-lesson` (API v2).
    ///
    /// Trả lesson user đang/sắp học (cho nút "Continue" trên home screen).
    /// Nil khi onboarding chưa hoàn thành.
    public func currentLesson() async throws -> Lesson? {
        let endpoint = Endpoint(path: "learning/current-lesson", method: .get)
        let wrapped: CurrentLessonResponse = try await http.sendUnwrapped(
            endpoint, decode: CurrentLessonResponse.self
        )
        return wrapped.lesson
    }

    /// `GET /learning/lesson-stats` (API v2 — đổi tên từ `/learning/progress` v1).
    public func lessonStats() async throws -> LessonStats {
        let endpoint = Endpoint(path: "learning/lesson-stats", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: LessonStats.self)
    }

    /// `GET /learning/dashboard?days=&period=` (API v2).
    ///
    /// Home screen data: trạng thái học, quality score chart, learning time chart,
    /// overall language profile.
    public func dashboard(
        days: Int = 7,
        period: DashboardPeriod = .week
    ) async throws -> Dashboard {
        let endpoint = Endpoint(
            path: "learning/dashboard",
            method: .get,
            queryItems: [
                URLQueryItem(name: "days", value: String(days)),
                URLQueryItem(name: "period", value: period.rawValue)
            ]
        )
        return try await http.sendUnwrapped(endpoint, decode: Dashboard.self)
    }

    // MARK: - Conversation

    /// `POST /conversations` — tạo 1 conversation gắn với lesson.
    ///
    /// HTTP 201. Trả nguyên `CreateConversationResponse` để caller có thêm metadata
    /// (`title`, `providerThreadId`, ...). Dùng `.id` làm `conversationId` cho session/quiz/score.
    ///
    /// - Parameters:
    ///   - lessonId: ID của lesson cần gắn.
    ///   - source: `.lp` (default server-side) hoặc `.explore` cho session từ tab Explore.
    ///     Bỏ qua → server hiểu là LP.
    ///   - title: Tiêu đề custom; nil → server auto-generate.
    public func createConversation(
        lessonId: String,
        source: ConversationSource? = nil,
        title: String? = nil
    ) async throws -> CreateConversationResponse {
        let body = try encodeBody(
            CreateConversationRequest(lessonId: lessonId, source: source, title: title)
        )
        let endpoint = Endpoint(path: "conversations", method: .post, body: body)
        return try await http.sendUnwrapped(endpoint, decode: CreateConversationResponse.self)
    }

    /// `GET /conversations/:conversationId/messages?page=&limit=` (API v2, paginated).
    ///
    /// Lịch sử tin nhắn của 1 conversation (cả user + assistant). Dùng để hiển thị
    /// transcript sau khi session kết thúc. Server cap `limit` ở 100.
    public func listMessages(
        conversationId: String,
        page: Int = 1,
        limit: Int = 20
    ) async throws -> PaginatedMessages {
        let endpoint = Endpoint(
            path: "conversations/\(conversationId)/messages",
            method: .get,
            queryItems: [
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "limit", value: String(limit))
            ]
        )
        return try await http.sendUnwrapped(endpoint, decode: PaginatedMessages.self)
    }

    // MARK: - Quiz + scoring

    /// `GET /learning/session/:convId/quizzes` (API v2).
    ///
    /// Trả list quiz LLM đã chọn cho conversation (= `selectedQuizIds` từ SSE).
    /// Item shape khớp với `LessonDetail.questions[]`.
    public func quizList(conversationId: String) async throws -> [Question] {
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/quizzes",
            method: .get
        )
        return try await http.sendUnwrapped(endpoint, decode: [Question].self)
    }

    /// `GET /learning/session/:convId/quizzes/:quizId` (API v2).
    ///
    /// **Lưu ý**: gọi method này lần đầu sẽ **start per-quiz timer server-side**.
    /// Sau đó `quizEval` cho `quizId` này có thể fail 408 (`ERR105`) nếu hết giờ.
    public func quizDetail(
        conversationId: String,
        quizId: String
    ) async throws -> Question {
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/quizzes/\(quizId)",
            method: .get
        )
        return try await http.sendUnwrapped(endpoint, decode: Question.self)
    }

    /// `POST /learning/session/:convId/quiz-eval`.
    ///
    /// Khi response `allQuizCompleted == true`, gọi `scoreLesson(...)` để finalize.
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

    /// `POST /v1/learning/session/:convId/score` (HTTP 201, API v2 — section 5.8).
    ///
    /// Hoạt động cho **cả LP và Explore** session — backend tự phân biệt qua `conversationId`.
    /// Finalize lesson, unlock lesson kế (LP) hoặc upsert progress (Explore).
    public func scoreLesson(conversationId: String) async throws -> LessonScore {
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/score",
            method: .post
        )
        return try await http.sendUnwrapped(endpoint, decode: LessonScore.self)
    }

    // MARK: - Internal wrappers

    private func encodeBody<T: Encodable>(_ body: T) throws -> Data {
        do {
            return try encoder.encode(body)
        } catch {
            throw ApeError.encodingFailed(underlying: error)
        }
    }
}
