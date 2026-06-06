# AperoServiceKitSwift

Thư viện iOS/macOS wrap **Apero Learning API**. Đóng gói SPM (source) hoặc XCFramework (binary closed-source).

**Repository:** [github.com/Apero-Vibecode/VSL-AperoServiceKitSwift](https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift)

Tên module SPM: `AperoServiceKitSwift` — `import AperoServiceKitSwift`

- **Platform:** iOS 16+, macOS 13+
- **Swift:** 5.10+, hỗ trợ Swift 6 strict concurrency
- **API style:** async/await · Combine Publisher · closure callback
- **Streaming:** SSE (Server-Sent Events) cho session learning với 7 event types
- **Upload:** foreground + background URLSession + presigned-URL flow (raw PUT)
- **Auth:** access + refresh token, tự refresh khi `ERR108`

---

## Mục lục
1. [Kiến trúc](#1-kiến-trúc)
2. [Cài đặt](#2-cài-đặt)
3. [Khởi tạo](#3-khởi-tạo)
4. [Auth (login / refresh / me / logout)](#4-auth)
5. [Learning flow — non-stream](#5-learning-non-stream)
6. [Learning flow — stream session (SSE)](#6-learning-stream-session)
7. [Explore flow](#7-explore-flow)
8. [Upload qua presigned URL](#8-upload-qua-presigned-url)
9. [Error model + retry](#9-error-model--retry)
10. [Test với `URLProtocol` mock](#10-test)
11. [Mở rộng](#11-mở-rộng)

---

## 1. Kiến trúc

```
Sources/AperoServiceKitSwift/
├── Core/         Public API: ApeClient, ApeConfig, ApeError, TokenStore,
│                              AuthService, LearningService, UploadService
├── Models/       Public DTOs: Auth/, Learning/, Upload/
├── Networking/   Internal: HTTPClient, Endpoint, ApeEnvelope,
│                            *Uploader, MultipartFormData, RetryPolicy, TimestampManager
└── Streaming/    Internal: LearningSSEParser; Public: LearningStreamEvent
```

Single source of truth:

```
ApeClient
  ├── auth     ──┐
  ├── learning ──┼─► HTTPClient ─► Endpoint.makeRequest ─► ApeConfig.buildHeaders
  └── upload   ──┘                       │                        │
                                         ▼                        ▼
                                   URLSession        TokenStore (snapshot accessToken)
                                                     + TimestampManager
                                                     + signatureProvider closure
```

Toàn bộ request đi qua `HTTPClient` → `Endpoint.makeRequest` → `ApeConfig.buildHeaders`.
Không có path nào tự build `URLRequest` ngoài `HTTPClient.putAbsolute` (dành riêng presigned PUT).

---

## 2. Cài đặt

### Option 1: SPM qua GitHub

Thêm vào `Package.swift`:

```swift
.package(url: "https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift.git", from: "1.0.0")
```

Hoặc trong Xcode: **File → Add Package Dependencies** → nhập URL:
```
https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift.git
```

### Option 2: XCFramework (binary)

Chạy script build:
```bash
./Scripts/build-xcframework.sh
```
→ Output: `build/AperoServiceKitSwift.xcframework`

Kéo `AperoServiceKitSwift.xcframework` vào Xcode project và đảm bảo **Embed & Sign** được chọn.

---

## 3. Khởi tạo

```swift
import AperoServiceKitSwift

let config = ApeConfig(
    appName: "MyApp",
    baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!,
    bundleId: "vn.apero.MyApp",
    // Optional: timestamp sync với server
    timestampConfig: TimestampConfig(path: "api/timestamp"),
    // Optional: closure refresh — gọi khi backend trả ERR108
    tokenRefresher: { refreshToken in
        // App tự gọi POST /auth/refresh (hoặc AuthService) và trả token mới.
        let url = URL(string: "...")!
        // ... fetch ...
        return (accessToken: "newAccess", refreshToken: "newRefresh")
    },
    // Optional: signature x-api-signature (scheme do app cung cấp)
    signatureProvider: { method, path, body, timestamp in
        // App implement HMAC-SHA256 hoặc scheme khác.
        return "your-signature"
    }
)
let client = ApeClient(config: config)
```

**Persist token:** SDK chỉ giữ token in-memory trong `TokenStore` actor. App tự lưu Keychain/UserDefaults và inject lại khi khởi động:

```swift
let (access, refresh) = await keychain.loadTokens()
await config.tokenStore.update(access: access, refresh: refresh)
```

---

## 4. Auth

```swift
// Login (no auth required) — tự update tokenStore
let login = try await client.auth.login(deviceId: deviceId)
await keychain.save(access: login.accessToken, refresh: login.refreshToken)

// Refresh (manual). Tự update tokenStore.
// Hàm này dùng refreshToken trong Authorization header.
let refreshed = try await client.auth.refresh()

// Current user
let me = try await client.auth.me()

// Logout
try await client.auth.logout()
await config.tokenStore.clear()
```

`ApeError.unauthorized(errorCode:)` → caller phải clear token và redirect login.

---

## 5. Learning — non-stream

```swift
// Onboarding (sau lần login đầu)
try await client.learning.onboarding(.init(
    currentCEFR: .A1,
    userName: "Minh",
    targetCEFR: .B1,
    lessonsPerWeek: 10
))

// List + chọn lesson
let lessons = try await client.learning.listLessons()
let detail  = try await client.learning.lessonDetail(id: lessons[0].id)

// Tạo conversation gắn với lesson
let convId = try await client.learning.createConversation(lessonId: detail.id)

// Sau khi học xong (xem §6), chấm quiz từng câu
for quizId in selectedQuizIds {
    let result = try await client.learning.quizEval(
        conversationId: convId,
        request: .init(quizId: quizId, userAnswer: .index(1))
    )
}

// Finalize lesson score
let score = try await client.learning.scoreLesson(conversationId: convId)

// Mỗi 3 lessons → refresh overall profile
let profile = try await client.learning.scoreOverall()

// Timeout (khi client-side timer hết)
let timeout = try await client.learning.sessionTimeout(conversationId: convId, type: .lesson)

// Progress
let progress = try await client.learning.progress()
let rolling = try await client.learning.rollingScore(
    startDate: Date.now.addingTimeInterval(-30*86400),
    endDate: Date.now
)
let history = try await client.learning.lessonScoreHistory(lessonId: detail.id)
```

---

## 6. Learning — stream session (SSE)

```swift
// Async/await — 3 biến thể đều build trên cùng AsyncThrowingStream gốc

// Mở turn đầu (greeting) — body rỗng
for try await event in client.learning.streamSession(conversationId: convId) {
    switch event {
    case .streamChunk(let content):
        textBuffer.append(content)
    case .lessonTurn(let payload):
        showCorrection(payload.correction)
        if payload.flags.isFinished {
            prepareQuiz(payload.selectedQuizIds)
        }
    case .ttsReady(let key):
        play(url: cdnBase.appendingPathComponent(key))
    case .ttsError, .ttsTimeout:
        // non-fatal — show text only
        break
    case .streamEnd(_, _, let isFinished, let quizIds):
        if isFinished { showQuizScreen(quizIds) }
    case .error(let message):
        showError(message)
    }
}

// Closure variant — cho UIKit
let streamTask = client.learning.streamSession(
    conversationId: convId,
    turn: SessionTurnRequest(message: "I worked at ABC Corp"),
    onEvent: { event in ... },
    onComplete: { result in ... }
)
// streamTask.cancel() khi user back/destroy

// Combine variant
#if canImport(Combine)
let cancellable = client.learning
    .streamSessionPublisher(conversationId: convId)
    .receive(on: DispatchQueue.main)
    .sink(receiveCompletion: { ... }, receiveValue: { event in ... })
#endif
```

7 event types: `streamChunk`, `lessonTurn`, `ttsReady`, `ttsError`, `ttsTimeout`, `streamEnd`, `error`. Event type không nhận biết bị **skip** (forward-compat khi server thêm event mới).

---

## 7. Explore flow

Flow song song với Learning Path: user duyệt **Context → Topic → Scenario**, chọn 1 lesson (1 lesson / CEFR level), rồi vào pipeline session/quiz/score **y hệt LP**.

```swift
// 1. List context (Work, Daily Life, Travel, ...)
let contexts = try await client.explore.listContexts()

// 2. Topics + scenarios trong 1 context. `level` optional — bỏ qua = tất cả level.
let topics = try await client.explore.listTopics(
    contextId: contexts[0].id,
    level: .B1
)

// 3. Mỗi scenario có sẵn `availableLessons` (A1→C2, 1 lesson/level).
//    Pick lesson user chọn (UI nên highlight `recommended == true`).
let scenario = topics[0].scenarios[0]
let lesson = scenario.availableLessons.first { $0.recommended } ?? scenario.availableLessons[0]

// 4. Tạo conversation với `source: .explore` — bắt buộc cho Explore.
let conv = try await client.learning.createConversation(
    lessonId: lesson.lessonId,
    source: .explore
)

// 5. Stream session → quiz → score — IDENTICAL với LP flow ở §6.
for try await event in client.learning.streamSession(conversationId: conv.id) { ... }
let score = try await client.learning.scoreLesson(conversationId: conv.id)

// 6. Reset progress 1 scenario (mất hết completion, conversation cũ bị soft-delete).
_ = try await client.explore.resetScenario(scenarioId: scenario.id)
```

**`ExploreScenarioState` cho UI button**:
- `.start` — chưa học bài nào trong scenario.
- `.resume` — đang dở (`0 < completedCount < totalCount`).
- `.startOver` — đã hoàn thành tất cả level (gợi ý gọi `resetScenario`).

> Side-effect của `scoreLesson` ở Explore: `ExploreCompletion` được upsert (progress % auto-update), conversation bị soft-delete, **không** lưu `LessonScore` vào DB. `nextLesson` có thể `nil` khi user đang ở `C2`.

---

## 8. Upload qua presigned URL

```swift
// Upload audio mp3
let key = try await client.upload.uploadAudio(
    data: audioData,
    fileName: "recording.mp3",
    contentType: "audio/mpeg",
    onProgress: { fraction in print("upload \(fraction*100)%") }
)
// Dùng key làm audioUrl cho session turn:
let turn = SessionTurnRequest(message: "Hello", audioUrl: key)
```

Flow internal:
1. `GET /upload/presigned-url?fileName=...&contentType=...&size=...` → `{url, key}`.
2. `PUT <url>` raw binary (SDK **không** inject Authorization/App-name — presigned URL đã ký).
3. Trả `key`.

> **Lưu ý**: presigned URL hết hạn sau `expiresIn` giây (thường ~1h). Upload chậm hơn → S3 trả 403, caller tự xin URL mới.

---

## 9. Error model + retry

`ApeError` cases caller có thể catch:

| Case | Khi nào | Action |
|---|---|---|
| `.invalidURL` | URL build từ config sai | Bug — log + fix config |
| `.encodingFailed` | JSONEncoder fail | Log payload |
| `.decodingFailed` | Response không khớp schema | Backend breaking change? |
| `.transport` | Timeout, mất mạng | Hiển thị retry (upload đã tự retry) |
| `.server(statusCode:, body:)` | Non-2xx không có error envelope | HTML / fallback page |
| `.api(statusCode:, errorCode:, message:, correlationId:)` | Non-2xx có `errorCode` chuẩn | Match `errorCode` — show error field |
| `.unauthorized(errorCode:)` | `ERR15` / `ERR109` | **Clear token + redirect login** |
| `.malformedStream` | SSE bị hỏng | Show error, đóng stream |
| `.cancelled` | Caller hủy task | Im lặng (user action) |
| `.backgroundSessionNotConfigured` | Gọi `backgroundUpload*` thiếu config | Set `backgroundSessionIdentifier` |
| `.unknown` | Trường hợp ngoài luồng | Log + investigate |

Auto retry-on-401: SDK detect `ERR108` (access expired) → gọi `tokenRefresher` → retry **đúng 1 lần**. Nếu refresher fail → throw lỗi gốc cho caller. `ERR15`/`ERR109` không retry, throw `.unauthorized` ngay.

`RetryPolicy` cho upload (transport + 5xx) giữ nguyên — `none` / `default (3 retries, exponential)` / `aggressive (5 retries)`.

---

## 10. Test

Mock URLSession qua `URLProtocol` — tham khảo `Tests/AperoServiceKitSwiftTests/MockURLProtocol.swift`:

```swift
let config = ApeConfig(
    appName: "Test",
    baseURL: URL(string: "https://example.com/v1")!,
    sessionConfiguration: makeMockSessionConfig()  // gắn MockURLProtocol
)
MockURLProtocol.responder = { req in
    let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
    return (resp, Data(jsonString.utf8))
}
let client = ApeClient(config: config)
```

Background upload **không** mock được qua `URLProtocol` — phải test trên device thật.

---

## 11. Mở rộng

Thêm endpoint mới — bắt buộc qua `HTTPClient` (đừng build `URLRequest` tự do):

1. Define request/response Codable trong `Models/`.
2. Trong service tương ứng (`AuthService` / `LearningService` / `UploadService`), build:
   ```swift
   let body = try JSONEncoder().encode(req)
   let endpoint = Endpoint(path: "your/path", method: .post, body: body)
   return try await http.sendUnwrapped(endpoint, decode: ResponseType.self)
   ```
3. Hoặc raw cho endpoint không follow envelope:
   ```swift
   return try await http.sendRaw(endpoint)   // raw Data
   try await http.send(endpoint, decode: ResponseType.self)  // decode thẳng (no unwrap)
   ```

Streaming endpoint mới → reuse `LearningSSEParser` pattern hoặc viết parser riêng dùng `http.bytes(for:)`.

Xem `docs/MODULE_FLOW.md` cho chi tiết luồng internal, `docs/APERO_USAGE.md` cho ví dụ end-to-end.
