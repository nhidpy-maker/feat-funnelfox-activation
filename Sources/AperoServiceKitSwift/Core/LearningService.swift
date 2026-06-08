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

    // MARK: - Talk timer (pause/resume — §5.4b)

    /// `POST /learning/session/:convId/talk/start` — **resume** phần thời gian talk còn lại
    /// sau khi pause (`pending` → `running`).
    ///
    /// **Không dùng để bắt đầu lần đầu**: timer thật sự start khi user gửi message đầu tiên qua
    /// `streamSession` (§5.4). Gọi lúc `notStarted` là **no-op** (trả `notStarted`); lúc `expired`
    /// cũng no-op (trả `expired` → FE chuyển sang phase quiz). Idempotent theo trạng thái.
    ///
    /// ⚠️ **Bot độc thoại KHÔNG đốt giờ:** chừng nào user chưa gửi message đầu tiên, đồng hồ đứng
    /// yên kể cả khi bot đã nói nhiều lượt — chuỗi "vào lesson → bot nói → user im lặng →
    /// `talkEnd` → `talkStart`" sẽ trả `notStarted` với `remainingSec == timeTalkSec` (không phải
    /// bug). FE tự xử lý timeout-im-lặng phía client trong giai đoạn này.
    ///
    /// Nên gọi khi quay lại màn talk để đồng bộ `elapsedSec`/`remainingSec` cho đồng hồ đếm.
    ///
    /// Throws:
    /// - `.api(400, "ERR100", ...)` — conversation đã kết thúc, hoặc lesson không có `timeTalk`.
    /// - `.api(404, "ERR24", ...)` — conversation không tồn tại / không thuộc user.
    public func talkStart(conversationId: String) async throws -> TalkTimerState {
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/talk/start",
            method: .post
        )
        return try await http.sendUnwrapped(endpoint, decode: TalkTimerState.self)
    }

    /// `POST /learning/session/:convId/talk/end` — **pause** timer: chốt sổ số giây đã talk của
    /// lượt hiện tại vào `elapsedSec` và dừng đếm (`running` → `pending`).
    ///
    /// **FE phải gọi mỗi khi user rời màn hình talk** (background app, chuyển màn). Không gọi thì
    /// timer vẫn chạy — thời gian treo app bị tính vào giờ talk và conversation timeout đúng hạn.
    /// Idempotent theo trạng thái (gọi khi `notStarted`/`pending`/`expired` là no-op).
    ///
    /// Throws: như `talkStart` (`400 ERR100` / `404 ERR24`).
    public func talkEnd(conversationId: String) async throws -> TalkTimerState {
        let endpoint = Endpoint(
            path: "learning/session/\(conversationId)/talk/end",
            method: .post
        )
        return try await http.sendUnwrapped(endpoint, decode: TalkTimerState.self)
    }

    // MARK: - Text-to-Speech (§16)

    /// `POST /tts` — chuyển văn bản thành giọng nói, trả URL audio (§16).
    ///
    /// Voice **luôn là giọng mặc định** hệ thống — không nhận tham số voice. Dành cho nhu cầu đọc
    /// văn bản **ngoài** luồng session (vd nút loa nghe lại vocab/phrase); audio trong lesson vẫn
    /// tự sinh qua SSE `tts_ready` như cũ.
    ///
    /// Xử lý **đồng bộ** — văn bản dài có thể mất tới ~60s, nên request dùng timeout 65s (override
    /// mặc định 60s của config). Caller nên hiển thị loading.
    ///
    /// Throws:
    /// - `.api(400, "ERR16", ...)` — `text` rỗng / thiếu.
    /// - `.api(500, "ERR19", ...)` — workflow TTS lỗi / timeout / không trả được audio.
    public func textToSpeech(text: String) async throws -> TTSResponse {
        let body = try encodeBody(TTSRequest(text: text))
        let endpoint = Endpoint(
            path: "tts",
            method: .post,
            body: body,
            timeoutOverride: 65
        )
        return try await http.sendUnwrapped(endpoint, decode: TTSResponse.self)
    }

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
    ///
    /// **Tối đa 5 câu** (AI Core chọn ≤ 5 quiz/session); luôn là set của **lần talk hoàn tất
    /// gần nhất** — học lại lesson (vd sau khi regen learning path) thì set mới thay thế set cũ,
    /// không trộn dồn (changelog 2026-06-06).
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
