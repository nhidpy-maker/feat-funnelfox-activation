 Plan: Refactor AperoServiceKitSwift cho Apero Learning API (clean break)
  
 ▎ Refactor module để hoạt động với API mới (docs/MOBILE_API_INTEGRATION.md + Swagger 
 ▎ https://api-chatbot-ai-iip505.dev.aperogroup.ai/docs#/) — giữ nguyên kiến trúc 4 tầng, xoá hẳn code Qwen cũ.

 ---
 Context

 Module hiện tại được hình thành quanh Qwen (OpenAI-compatible) API. DTO public, header schema, error model, SSE
 parser, entry point (QwenClient) đều mang dấu vết Qwen.

 API mới khác Qwen ở 6 điểm cốt lõi:

 1. Response wrapper { statusCode, message, data, timestamp, path, traceId } — SDK hiện decode raw vào T, không hiểu
 wrapper.
 2. Error envelope với errorCode (vd ERR108) + correlationId — QwenError.server(statusCode:, body:) mất thông tin này.
 3. Token + refresh: accessToken + refreshToken, quy ước "401 + ERR108 → /auth/refresh → retry 1 lần".
 QwenConfig.apiKey là let tĩnh, không có hook refresh.
 4. Headers mới: x-api-bundleid, x-api-signature, App-name (khác casing X-App-Name).
 5. SSE typed events: 7 loại (stream_chunk, lesson_turn, tts_ready, tts_error, tts_timeout, stream_end, error) — không
 phải OpenAI delta.
 6. Presigned upload: GET /upload/presigned-url → raw PUT thẳng S3 (không qua baseURL, không header SDK).

 Quyết định scope đã chốt với user:
 - Xoá hẳn Qwen legacy (QwenClient, ChatMessage, ChatCompletion*, Models/ModelInfo, SSEParser cũ) → đổi tên public
 symbol khỏi prefix Qwen*.
 - TokenStore in-memory trong SDK (actor) — app tự persist Keychain/UserDefaults.
 - signatureProvider closure — app cung cấp scheme.
 - appNameHeaderKey configurable, default "App-name".

 Outcome: module vẫn giữ nguyên 4-layer architecture (Public Core → HTTPClient → Endpoint/Uploader → URLSession),
 nguyên tắc single-source-of-truth qua HTTPClient, ba transport (JSON / SSE / multipart) — chỉ thay nội dung DTO +
 header + service facade + SSE schema + thêm 1 đường raw-PUT cho presigned URL.

 ---
 Architecture invariants — GIỮ NGUYÊN

 - Mọi request đi qua HTTPClient.buildRequest → Endpoint.makeRequest(config:, streaming:, timestamp:) →
 <Config>.buildHeaders(extra:, timestamp:).
 - Public surface chỉ trong Core/ + Models/ + RetryPolicy + MultipartPart. Networking/ và Streaming/ là internal.
 - Ba transport: send/sendRaw (JSON), bytes(for:) (SSE), foregroundUpload/backgroundUpload (multipart). Không tách
 transport thứ tư — presigned PUT tái dùng ForegroundUploader.upload(request:body:onProgress:).
 - Retry chỉ áp cho upload + cho luồng auth-retry-on-401 (1 lần).
 - Background upload yêu cầu backgroundSessionIdentifier + AppDelegate hook (không đổi).
 - Header precedence: base → customHeaders → timestamp (nếu chưa có) → extraHeaders.
 - Test mock qua URLProtocol injection (sessionConfiguration).

 ---
 Rename map (Qwen → Ape)

 ┌────────────────────────────────────────────────────────────────────────────────────┬────────────────────────────┐
 │                                         Cũ                                         │            Mới             │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ QwenClient                                                                         │ xoá — thay bởi ApeClient   │
 │                                                                                    │ (composite)                │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ QwenConfig                                                                         │ ApeConfig                  │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ QwenError                                                                          │ ApeError                   │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ Streaming/SSEParser (Qwen-shaped)                                                  │ xoá — thay bởi             │
 │                                                                                    │ LearningSSEParser          │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ Models/ChatMessage                                                                 │ xoá                        │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ Models/ChatCompletion                                                              │ xoá                        │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ Models/Models (ModelInfo, ModelsResponse)                                          │ xoá                        │
 ├────────────────────────────────────────────────────────────────────────────────────┼────────────────────────────┤
 │ TimestampConfig, MultipartPart, RetryPolicy, HTTPClient, Endpoint,                 │ giữ nguyên (đã generic)    │
 │ ForegroundUploader, BackgroundUploader, MultipartFormData, TimestampManager        │                            │
 └────────────────────────────────────────────────────────────────────────────────────┴────────────────────────────┘

 Module name AperoServiceKitSwift không đổi.

 ---
 Thay đổi chi tiết

 1. Core/ApeConfig.swift (rename + extend từ QwenConfig)

 Mở rộng so với QwenConfig:

 public struct ApeConfig: Sendable {
     public let baseURL: URL
     public let appName: String
     public let appNameHeaderKey: String           // default "App-name"
     public let bundleId: String?                  // → x-api-bundleid
     public let customHeaders: [String: String]
     public let headerMode: HeaderMode             // .merge / .customOnly
     public let timestampConfig: TimestampConfig?  // giữ nguyên
     public let timeoutInterval: TimeInterval
     public let streamTimeoutInterval: TimeInterval
     public let sessionConfiguration: URLSessionConfiguration
     public let backgroundSessionIdentifier: String?
     public let tokenStore: TokenStore             // luôn có (default instance rỗng)
     public let tokenRefresher: (@Sendable (_ refreshToken: String) async throws -> RefreshResponse)?
     public let signatureProvider: (@Sendable (_ method: String, _ path: String, _ body: Data?, _ timestamp: Int) ->
 String)?
 }

 Loại bỏ apiKey (Qwen). Authorization Bearer giờ đọc từ tokenStore.accessToken (nil → bỏ header Authorization).

 buildHeaders mở rộng (nhánh .merge):
 1. Content-Type: application/json, Accept: application/json (unchanged).
 2. Authorization: Bearer <accessToken> nếu tokenStore.accessToken != nil.
 3. {appNameHeaderKey}: appName (default key App-name).
 4. x-api-bundleid: bundleId nếu set.
 5. Merge customHeaders (override default).
 6. Inject timestamp vào timestampConfig.headerName (nếu chưa set).
 7. Inject x-api-signature qua signatureProvider(method, path, body, timestamp) (nếu set).
 8. Apply extra (per-request, override mọi thứ).

 Lưu ý: buildHeaders hiện tại sync. tokenStore là actor → cần làm buildHeaders async, hoặc snapshot token trước khi
 gọi. Chọn snapshot: HTTPClient.buildRequest (đã async) lấy let access = await config.tokenStore.accessToken rồi truyền
  vào Endpoint.makeRequest(config:, streaming:, timestamp:, accessTokenOverride:). Giữ buildHeaders sync.

 2. Core/TokenStore.swift (mới)

 public actor TokenStore {
     public private(set) var accessToken: String?
     public private(set) var refreshToken: String?
     public init(accessToken: String? = nil, refreshToken: String? = nil)
     public func update(access: String?, refresh: String?)
     public func clear()
 }

 App host load token từ Keychain → await tokenStore.update(...) lúc khởi động. Sau login / refresh, AuthService tự
 update. Sau logout hoặc .unauthorized → app gọi clear().

 3. Core/ApeError.swift (rename + restructure từ QwenError)

 public enum ApeError: Error, Sendable {
     case invalidURL
     case encodingFailed(underlying: Error)
     case decodingFailed(underlying: Error)
     case transport(underlying: Error)
     case server(statusCode: Int, body: String?)              // fallback khi không decode được envelope
     case api(statusCode: Int, errorCode: String, message: String?, correlationId: String?)
     case unauthorized(errorCode: String)                      // ERR15 / ERR109 — caller clear token + redirect
     case malformedStream(reason: String)
     case cancelled
     case backgroundSessionNotConfigured
     case unknown(message: String)
 }

 Thêm enum tham chiếu (không phải tham số throw):

 public enum ApeErrorCode: String, Sendable {
     case ERR15, ERR16, ERR17, ERR18, ERR19, ERR20, ERR24, ERR100, ERR107, ERR108, ERR109, ERR111
 }

 4. Networking/HTTPClient.swift (mở rộng)

 Sửa nhẹ — không tách thêm transport mới:

 - validate(response:, data:) mở rộng: trên non-2xx, attempt decode ErrorEnvelope (xem §5). Nếu được → throw .api /
 .unauthorized; nếu không → .server như cũ.
 - Thêm sendUnwrapped<T: Decodable>(_ endpoint:) async throws -> T — internal. Bên trong: gọi send(_, decode:
 ApeEnvelope<T>.self), nếu envelope.data == nil throw .decodingFailed.
 - Thêm sendUnwrappedRaw(_ endpoint:) async throws -> Data — giữ luồng raw cho endpoint không cần unwrap (presigned URL
  response cũng đi qua envelope nên dùng sendUnwrapped).
 - Thêm withAuth401Retry: wrapper bọc 1 call, nếu throw .api(401, "ERR108", ...) và config.tokenRefresher != nil:
   a. let new = try await config.tokenRefresher(currentRefresh)
   b. await tokenStore.update(access: new.accessToken, refresh: new.refreshToken)
   c. Retry call đúng 1 lần (build request mới).
 - Áp withAuth401Retry quanh: send, sendRaw, sendUnwrapped, foregroundUpload. Streaming bytes(for:) cũng wrap nhưng chỉ
  check trước khi mở stream (sau khi stream mở thì không retry).
 - Thêm putAbsolute(url:, body:, contentType:, onProgress:) — bypass Endpoint/buildHeaders, build URLRequest thẳng từ
 absolute URL, dùng foregroundUploader.upload(request:body:onProgress:). Dùng cho presigned PUT.

 Existing withRetry(policy:) (cho upload) giữ nguyên. RetryPolicy.shouldRetry mở rộng:
 - .api(statusCode: 5xx, _, _, _) → retry.
 - .api(4xx), .unauthorized → no retry (đã có hook 401 riêng).

 5. Networking/ApeEnvelope.swift (mới)

 struct ApeEnvelope<T: Decodable>: Decodable {
     let statusCode: Int
     let message: String?
     let data: T?
     let traceId: String?
 }

 struct ApeErrorEnvelope: Decodable {
     let statusCode: Int
     let message: String?
     let errorCode: String?
     let correlationId: String?
     let path: String?
 }

 HTTPClient.validate dùng ApeErrorEnvelope để build .api / .unauthorized.

 6. Streaming/LearningSSEParser.swift + Streaming/LearningStreamEvent.swift (mới)

 Replace SSEParser. Parse cả event: line và data: payload; nguồn chân lý cho discriminator là field type trong JSON
 data: (theo doc đảm bảo nhất quán):

 public enum LearningStreamEvent: Sendable {
     case streamChunk(content: String)
     case lessonTurn(LessonTurnPayload)
     case ttsReady(audioUrl: String)
     case ttsError(code: String, reason: String, retryable: Bool)
     case ttsTimeout(code: String, reason: String, retryable: Bool)
     case streamEnd(text: String?, audioUrl: String?, isFinished: Bool, selectedQuizIds: [String])
     case error(message: String)
 }

 enum LearningSSEParser {
     static func events(from bytes: URLSession.AsyncBytes)
         -> AsyncThrowingStream<LearningStreamEvent, Error>
 }

 Pattern y hệt SSEParser.chunks(from:) cũ:
 - Loop bytes.lines, gom dòng data:, parse type discriminator → decode payload phù hợp.
 - CancellationError / URLError.cancelled → ApeError.cancelled.
 - JSON malformed → ApeError.malformedStream(reason:).

 7. Models/Auth/*.swift (mới)

 - LoginRequest.swift — { deviceId: String }.
 - LoginResponse.swift — { accessToken, refreshToken, user: User }.
 - RefreshResponse.swift — { accessToken, refreshToken }.
 - User.swift — full schema từ doc 4.1.

 8. Models/Learning/*.swift (mới)

 - Lesson.swift — list item; LessonStatus { AVAILABLE, LOCKED, COMPLETED }.
 - LessonDetail.swift + nested: Scenario, LevelInfo, Mission, Vocabulary, Phrase, Question, QuizType, QuizPayload.
 - QuizPayload là enum tagged theo type:
 public enum QuizPayload: Sendable {
     case mcq(options: [String], correctIndex: Int)
     case readAloud(promptDisplay: String)
     case sentenceBuild(wordGiven: [String], examples: [String])
 }
 - Codable tự viết (init(from:) đọc type ở Question-level, decode payload theo).
 - OnboardingRequest.swift.
 - LessonScore.swift, DimensionScore.swift.
 - Progress.swift, RollingScore.swift, OverallProfile.swift.
 - LessonTurnPayload.swift (cho SSE lesson_turn).
 - SessionTurnRequest.swift — { message: String? = nil, audioUrl: String? = nil }.
 - QuizEvalRequest.swift — { quiz_id, user_answer }. UserAnswer enum .index(Int) | .text(String); Codable encode trực
 tiếp.
 - LessonScoreHistoryItem.swift.

 9. Models/Upload/PresignedURLResponse.swift (mới)

 public struct PresignedURLResponse: Codable, Sendable {
     public let url: URL
     public let key: String
     public let expiresIn: Int
 }

 10. Core/AuthService.swift (mới)

 public actor AuthService {
     init(http: HTTPClient)
     public func login(deviceId: String) async throws -> LoginResponse
     public func refresh() async throws -> RefreshResponse
     public func me() async throws -> User
     public func logout() async throws
 }

 - login: POST /auth/login, response qua sendUnwrapped. Tự update token vào tokenStore.
 - refresh: POST /auth/refresh với refreshToken thay vì accessToken trong Authorization. Implement bằng cách truyền
 extraHeaders["Authorization"] = "Bearer \(refreshToken)". Tự update token.
 - me / logout: standard Bearer.

 11. Core/LearningService.swift (mới)

 public final class LearningService: @unchecked Sendable {
     init(http: HTTPClient)

     // Onboarding & lessons
     public func onboarding(_ req: OnboardingRequest) async throws
     public func listLessons() async throws -> [Lesson]
     public func lessonDetail(id: String) async throws -> LessonDetail

     // Conversation + session
     public func createConversation(lessonId: String) async throws -> String       // returns convId
     public func streamSession(conversationId: String, turn: SessionTurnRequest)
         -> AsyncThrowingStream<LearningStreamEvent, Error>
     public func streamSession(conversationId:, turn:, onEvent:, onComplete:) -> StreamTask
     #if canImport(Combine)
     public func streamSessionPublisher(conversationId:, turn:) -> AnyPublisher<LearningStreamEvent, Error>
     #endif

     // Quiz + scoring
     public func quizEval(conversationId: String, request: QuizEvalRequest) async throws -> QuizEvalResponse
     public func scoreLesson(conversationId: String) async throws -> LessonScore
     public func scoreOverall() async throws -> OverallProfile
     public func sessionTimeout(conversationId: String, type: TimeoutType) async throws -> TimeoutResponse

     // Progress
     public func progress() async throws -> Progress
     public func rollingScore(startDate: Date, endDate: Date) async throws -> RollingScore
     public func lessonScoreHistory(lessonId: String) async throws -> [LessonScoreHistoryItem]
 }

 Stream session theo đúng pattern streamChat cũ — 3 biến thể (async/closure/Combine), StreamTask để cancel.

 12. Core/UploadService.swift (mới)

 public actor UploadService {
     init(http: HTTPClient)
     public func presignedURL(fileName: String, contentType: String, size: Int? = nil)
         async throws -> PresignedURLResponse
     public func uploadAudio(data: Data, filename: String, contentType: String,
                             onProgress: (@Sendable (Double) -> Void)? = nil)
         async throws -> String  // → returns S3 key
     public func uploadFile(fileURL: URL, contentType: String,
                             onProgress: (@Sendable (Double) -> Void)? = nil)
         async throws -> String
 }

 uploadAudio/uploadFile 2 bước:
 1. GET /upload/presigned-url (no auth required) → presigned URL.
 2. http.putAbsolute(url: presigned.url, body: data, contentType:, onProgress:).
 3. Trả presigned.key.

 13. Core/ApeClient.swift (mới — entry point)

 public final class ApeClient: @unchecked Sendable {
     public let auth: AuthService
     public let learning: LearningService
     public let upload: UploadService
     public init(config: ApeConfig) {
         let http = HTTPClient(config: config)
         self.auth = AuthService(http: http)
         self.learning = LearningService(http: http)
         self.upload = UploadService(http: http)
     }
     public func handleBackgroundEvents(identifier: String, completionHandler: @escaping @Sendable () -> Void)
     public func refreshTimestamp() async
     public func currentTimestamp() async -> Int?
 }

 3 service share 1 HTTPClient (1 URLSession, 1 TimestampManager, 1 BackgroundUploader, 1 ForegroundUploader).

 ---
 Files được sửa / tạo / xoá

 Xoá:
 - Sources/AperoServiceKitSwift/Core/QwenClient.swift
 - Sources/AperoServiceKitSwift/Core/QwenConfig.swift (sẽ thay bằng ApeConfig.swift)
 - Sources/AperoServiceKitSwift/Core/QwenError.swift (sẽ thay bằng ApeError.swift)
 - Sources/AperoServiceKitSwift/Streaming/SSEParser.swift
 - Sources/AperoServiceKitSwift/Models/ChatMessage.swift
 - Sources/AperoServiceKitSwift/Models/ChatCompletion.swift
 - Sources/AperoServiceKitSwift/Models/Models.swift

 Sửa:
 - Sources/AperoServiceKitSwift/Networking/HTTPClient.swift — đổi type config thành ApeConfig, thêm sendUnwrapped,
 putAbsolute, withAuth401Retry, mở rộng validate.
 - Sources/AperoServiceKitSwift/Networking/Endpoint.swift — makeRequest(config: ApeConfig, ...).
 - Sources/AperoServiceKitSwift/Networking/RetryPolicy.swift — shouldRetry xử lý .api 5xx và .unauthorized (no retry).
 - Sources/AperoServiceKitSwift/Networking/TimestampManager.swift — config type rename.
 - Sources/AperoServiceKitSwift/Networking/MultipartFormData.swift — không đổi (đã generic).
 - Sources/AperoServiceKitSwift/Networking/ForegroundUploader.swift, BackgroundUploader.swift — type-import thuần, có
 thể không đổi.
 - Tests/AperoServiceKitSwiftTests/AperoServiceKitSwiftTests.swift — rewrite cho ApeConfig/ApeError/envelope/auth
 retry.
 - README.md — rewrite ví dụ theo ApeClient.
 - docs/MODULE_FLOW.md — update header/error/SSE section.

 Tạo:
 - Sources/AperoServiceKitSwift/Core/ApeConfig.swift
 - Sources/AperoServiceKitSwift/Core/ApeError.swift
 - Sources/AperoServiceKitSwift/Core/ApeClient.swift
 - Sources/AperoServiceKitSwift/Core/TokenStore.swift
 - Sources/AperoServiceKitSwift/Core/AuthService.swift
 - Sources/AperoServiceKitSwift/Core/LearningService.swift
 - Sources/AperoServiceKitSwift/Core/UploadService.swift
 - Sources/AperoServiceKitSwift/Networking/ApeEnvelope.swift
 - Sources/AperoServiceKitSwift/Streaming/LearningStreamEvent.swift
 - Sources/AperoServiceKitSwift/Streaming/LearningSSEParser.swift
 - Sources/AperoServiceKitSwift/Models/Auth/{LoginRequest,LoginResponse,RefreshResponse,User}.swift
 - Sources/AperoServiceKitSwift/Models/Learning/{Lesson,LessonDetail,LessonStatus,Mission,Scenario,Vocabulary,Phrase,Qu
 estion,QuizType,QuizPayload,OnboardingRequest,LessonScore,DimensionScore,Progress,RollingScore,OverallProfile,LessonTu
 rnPayload,SessionTurnRequest,QuizEvalRequest,QuizEvalResponse,TimeoutResponse,LessonScoreHistoryItem}.swift
 - Sources/AperoServiceKitSwift/Models/Upload/PresignedURLResponse.swift
 - Test files mới cho mỗi phase (xem §Verification).

 ---
 Thứ tự thực thi (phasing)

 Mỗi phase mở 1 PR riêng, swift test xanh trước khi qua phase sau.

 Phase 1 — Rename & cleanup (chỉ rename, code đỏ trên branch)
 - Xoá file Qwen legacy (QwenClient, ChatMessage, ChatCompletion, Models, SSEParser).
 - Rename QwenConfig → ApeConfig (chưa thêm field mới).
 - Rename QwenError → ApeError (chưa thêm case mới).
 - Update HTTPClient/Endpoint/RetryPolicy/TimestampManager/Uploaders chỉ đổi type-import.
 - Test cũ chỉnh import để build qua.

 Phase 2 — Foundation: envelope + token + headers mới
 - Thêm TokenStore, ApeEnvelope, ApeErrorEnvelope.
 - Mở rộng ApeConfig với bundleId, signatureProvider, tokenStore, tokenRefresher, appNameHeaderKey.
 - Mở rộng ApeError với .api + .unauthorized.
 - HTTPClient.validate mở rộng decode error envelope.
 - HTTPClient.sendUnwrapped mới.
 - Test: header injection (bundleId, signature, App-name key), envelope decode success/fail, error envelope decode
 401/400/500.

 Phase 3 — Auth retry hook
 - HTTPClient.withAuth401Retry wrap quanh send/sendRaw/sendUnwrapped/foregroundUpload.
 - Test mock URLProtocol: 401 ERR108 lần 1 → mock tokenRefresher trả token mới → retry lần 2 200 OK; verify TokenStore
 được update.
 - Test: 401 ERR15 → throw .unauthorized không retry.
 - Test: 401 ERR108 nhưng refresh fail → throw lỗi gốc (hoặc .unauthorized tùy quy ước với app — chốt là throw lỗi từ
 refresher).

 Phase 4 — DTOs Apero (Auth + Learning + Upload)
 - Tạo toàn bộ Codable types. Mỗi nhóm có unit test JSON round-trip (decode sample từ doc → encode lại → so sánh).

 Phase 5 — Services non-stream
 - AuthService (login/refresh/me/logout).
 - LearningService non-stream (onboarding/lessons/detail/conv/quizEval/score/overall/timeout/progress/rolling/history).
 - UploadService.presignedURL.
 - Test integration mock cho mỗi service.

 Phase 6 — SSE event-typed
 - LearningStreamEvent + LearningSSEParser + LearningService.streamSession (3 biến thể).
 - Test feed payload doc cho mỗi event type → assert đúng case enum.
 - Test cancellation: dừng Task → ApeError.cancelled.

 Phase 7 — Presigned PUT upload
 - HTTPClient.putAbsolute.
 - UploadService.uploadAudio / uploadFile.
 - Test mock URLProtocol cho PUT absolute URL (verify body bytes + Content-Type).

 Phase 8 — Composite ApeClient + docs
 - ApeClient facade, handleBackgroundEvents, timestamp helpers.
 - README rewrite + docs/MODULE_FLOW.md update + docs/APERO_USAGE.md mới (ví dụ end-to-end login → onboarding → lesson
 → session SSE → quiz → score → upload).

 ---
 Verification

 - swift test sau mỗi phase. Coverage tối thiểu:
   - Phase 1: tất cả test cũ build + pass với type mới.
   - Phase 2:
       - bundleId set → header x-api-bundleid xuất hiện.
     - signatureProvider set → header x-api-signature xuất hiện, closure được gọi với method/path/body/timestamp đúng.
     - appNameHeaderKey custom → đúng key xuất hiện.
     - sendUnwrapped với {statusCode:200, data:T} → trả T; data:nil → throw .decodingFailed.
     - Error envelope: response 401 body {errorCode:"ERR108"} → throw .api(401, "ERR108", ...); ERR15 → .unauthorized.
   - Phase 3: chuỗi URLProtocol mock 401→200 với token refresh → 1 lần retry, success.
   - Phase 4: round-trip JSON cho mỗi DTO; sample từ doc.
   - Phase 5: mock từng endpoint, kiểm tra path/method/body/header đúng spec.
   - Phase 6: feed mỗi SSE event sample → assert đúng case LearningStreamEvent.
   - Phase 7: PUT absolute → URLRequest.url đúng (absolute, không append baseURL), body bytes match.
 - Build XCFramework: ./Scripts/build-xcframework.sh không lỗi sau Phase 8.
 - Smoke test thủ công DEV endpoint:
   - POST /auth/login với deviceId.
   - GET /learning/lessons (Bearer).
   - POST /conversations → convId.
   - POST /learning/session/:convId (SSE) → nhận đủ 7 event types.
   - Presigned PUT audio → key dùng được trong session turn tiếp.
   - 401 + ERR108 (chờ access token expire) → tự refresh + retry.
 - Background upload: verify thủ công trên device (không test được qua URLProtocol — đã ghi trong CLAUDE.md).

 ---
 Critical files cần đọc trước khi code

 - Sources/AperoServiceKitSwift/Networking/HTTPClient.swift — chỗ thêm sendUnwrapped + withAuth401Retry + putAbsolute.
 - Sources/AperoServiceKitSwift/Networking/Endpoint.swift — chỗ truyền access token snapshot vào buildHeaders.
 - Sources/AperoServiceKitSwift/Core/QwenConfig.swift — template cho ApeConfig.
 - Sources/AperoServiceKitSwift/Streaming/SSEParser.swift — template cho LearningSSEParser.
 - Sources/AperoServiceKitSwift/Networking/ForegroundUploader.swift — verify upload(request:body:onProgress:) đủ
 generic cho presigned PUT (đã rồi: chỉ cần URLRequest đầu vào).
 - docs/MOBILE_API_INTEGRATION.md — bible cho DTO + SSE + error code.
 - Swagger https://api-chatbot-ai-iip505.dev.aperogroup.ai/docs#/ — verify path/query exact (đặc biệt
 /upload/presigned-url content-type encoding, rolling-score date format).

 ---
 Reuse — không tạo mới những gì đã có

     ---
     Reuse — không tạo mới những gì đã có
 
     - MultipartFormData.build(parts:) + MimeTypeGuesser — vẫn dùng nếu sau này có endpoint multipart.
     - ForegroundUploader.upload(request:body:onProgress:) — reuse cho presigned PUT (chỉ cần URLRequest absolute).
     - BackgroundUploader.upload(endpoint:onProgress:) — reuse nếu cần presigned upload nền (Phase 7 optional).
     - TimestampManager — không đổi, vẫn inject qua Endpoint.makeRequest.
     - RetryPolicy exponential backoff + jitter — reuse cho cả upload và auth-retry (mặc dù auth retry chỉ 1 lần, dùng
     cùng kiểu wrap).
     - Endpoint + 3 transport HTTPClient — không đổi luồng, chỉ thêm method.

     ---
     Risks / lưu ý
 
     - Snapshot token vs actor: buildHeaders sync nên access token phải đọc await ở HTTPClient.buildRequest rồi truyền
     xuống Endpoint.makeRequest. Cần thay đổi signature Endpoint.makeRequest (thêm accessToken: String?) hoặc inject vào
      extraHeaders trước khi gọi. Chọn cách thứ hai cho gọn — HTTPClient.buildRequest snapshot token rồi truyền
     extraHeaders["Authorization"] = "Bearer ..." (override-friendly).
     - SSE retry: doc không nói retry stream. Giữ nguyên invariant "không retry streaming". withAuth401Retry chỉ áp cho
     phase mở stream (trước khi byte đầu tiên). Sau đó stream tự chết là caller chịu.
     - Presigned URL hết hạn: expiresIn ~ 1h. Nếu upload chậm hơn → S3 trả 403. Không retry tự động được (URL khác mới).
      Document rõ trong APERO_USAGE.md.
     - QuizPayload polymorphic Codable: Question.payload decode phụ thuộc Question.type. Cần custom init(from:) ở
     Question, không phải ở QuizPayload. Ghi rõ trong unit test.
     - Background upload + presigned: BackgroundUploader.upload(endpoint:) hiện build request từ Endpoint + config. Nếu
     sau này cần background presigned PUT, phải mở rộng background uploader nhận URLRequest thẳng. Phase 7 chỉ làm
     foreground; flag việc này cho phase mở rộng sau.
     - x-api-signature áp cho cả body multipart: signature đọc body: Data — multipart body khá lớn, cần chú ý cost của
     closure (hash body lớn). Doc app sẽ tự quyết.
 
