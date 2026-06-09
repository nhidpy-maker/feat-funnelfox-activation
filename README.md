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
4. [Bootstrap khi mở app (thứ tự gọi hàm)](#4-bootstrap-khi-mở-app)
5. [Auth (login / refresh / me / logout)](#5-auth)
6. [Learning flow — non-stream](#6-learning-non-stream)
7. [Learning flow — stream session (SSE)](#7-learning-stream-session)
8. [Explore flow](#8-explore-flow)
9. [Upload qua presigned URL](#9-upload-qua-presigned-url)
10. [Subscriptions (Apple + Stripe)](#10-subscriptions)
11. [Error model + retry](#11-error-model--retry)
12. [Test với `URLProtocol` mock](#12-test)
13. [Mở rộng](#13-mở-rộng)
14. [Release SDK lên GitHub](#14-release-sdk-lên-github)

> **Có gì mới ở phiên bản này (2026-06)?** Xem [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md) — hướng dẫn migrate các phần đã đổi: `flags.missionMomentTitle` trong SSE, khối `apple`/`stripe` của `/subscriptions/current` về cùng shape (**breaking**), `appleRegister` deprecated.

---

## 1. Kiến trúc

```
Sources/AperoServiceKitSwift/
├── Core/         Public API: ApeClient, ApeConfig, ApeError, TokenStore, AuthService,
│                              LearningService, ExploreService, SubscriptionService, UploadService
├── Models/       Public DTOs: Auth/, Learning/, Explore/, Subscription/, Upload/
├── Networking/   Internal: HTTPClient, Endpoint, ApeEnvelope,
│                            *Uploader, MultipartFormData, RetryPolicy, TimestampManager
└── Streaming/    Internal: LearningSSEParser; Public: LearningStreamEvent
```

Single source of truth:

```
ApeClient
  ├── auth          ──┐
  ├── learning      ──┤
  ├── explore       ──┼─► HTTPClient ─► Endpoint.makeRequest ─► ApeConfig.buildHeaders
  ├── subscriptions ──┤            │                        │
  └── upload        ──┘            ▼                        ▼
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

## 4. Bootstrap khi mở app

Phần này gom **đầy đủ các hàm app phải gọi/wire khi khởi động** — theo đúng thứ tự. Mục tiêu: từ lúc app launch tới lúc render được màn Home (hoặc Onboarding), không thiếu bước nào.

### 4.0. Bảng checklist

| # | Bước | Hàm SDK | Bắt buộc? | Khi nào |
|---|---|---|---|---|
| 1 | Wire AppDelegate background hook | `client.handleBackgroundEvents(identifier:completionHandler:)` | Chỉ khi dùng `backgroundUpload*` | `application(_:handleEventsForBackgroundURLSession:)` |
| 2 | Tạo config + client (singleton 1 lần) | `ApeConfig(...)` → `ApeClient(config:)` | ✅ | App launch |
| 3 | Restore token đã lưu | `await config.tokenStore.update(access:refresh:)` | ✅ | Ngay sau khi tạo client |
| 4 | Pre-warm timestamp | tự động trong `init` nếu set `timestampConfig` | Khuyến nghị | Tự chạy |
| 5 | Lấy/khôi phục phiên đăng nhập | `client.auth.login(deviceId:)` **hoặc** `client.auth.me()` | ✅ | Sau bước 3 |
| 6 | Gate onboarding | đọc `user.onboardingCompletedAt` → `client.learning.onboarding(...)` | ✅ | Sau khi có `user` |
| 7 | Nạp dữ liệu Home | `client.learning.dashboard()` + `client.learning.currentLesson()` | ✅ | Khi vào Home |
| 8 | Đồng bộ lại khi về foreground | `client.refreshTimestamp()` (+ `auth.me()` nếu cần) | Khuyến nghị | `scenePhase == .active` |

### 4.1. Wire AppDelegate background hook (làm trước tiên)

Nếu app có dùng `backgroundUpload*`, **phải** forward callback của hệ thống vào SDK — nếu không completion handler không bao giờ được gọi (xem §9). Bỏ qua bước này nếu chỉ dùng `uploadAudio` (foreground presigned PUT).

```swift
// AppDelegate
func application(
    _ application: UIApplication,
    handleEventsForBackgroundURLSession identifier: String,
    completionHandler: @escaping () -> Void
) {
    AppEnv.shared.apeClient.handleBackgroundEvents(
        identifier: identifier,
        completionHandler: completionHandler
    )
}
```

### 4.2. Tạo client 1 lần cho toàn app

`ApeClient` nên là **singleton** (giữ chung 1 `URLSession`, 1 `TokenStore`, 1 background session). Đừng tạo mới mỗi màn hình.

```swift
enum AppEnv {
    static let shared = AppEnv()
    let config: ApeConfig
    let apeClient: ApeClient

    private init() {
        self.config = ApeConfig(
            appName: "MyApp",
            baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/")!,
            bundleId: Bundle.main.bundleIdentifier,
            apiKey: "your-api-key",
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            backgroundSessionIdentifier: "vn.apero.MyApp.apekit.bg",
            signingConfig: SigningConfig(publicKeyPEM: Secrets.rsaPublicKeyPEM),
            tokenRefresher: { refreshToken in
                // SDK gọi closure này khi gặp ERR108. Tự gọi /auth/refresh và trả token mới.
                let resp = try await AppEnv.shared.apeClient.auth.refresh()
                return (accessToken: resp.accessToken, refreshToken: resp.refreshToken)
            }
        )
        self.apeClient = ApeClient(config: config)
    }
}
```

> ⚠️ `tokenRefresher` ở trên gọi `client.auth.refresh()` — an toàn vì `refresh()` chạy qua `sendUnwrappedNoAuthRetry` (không tự retry-on-401), nên **không** gây đệ quy. Token mới được `auth.refresh()` tự ghi vào `tokenStore`; **nhớ persist lại Keychain** trong handler đó (xem §4.5).

### 4.3. Restore token đã persist

SDK chỉ giữ token trong RAM. App tự đọc Keychain và inject lại **trước khi** gọi bất kỳ endpoint cần auth nào:

```swift
func restoreSession() async {
    let (access, refresh) = keychain.loadTokens()   // app tự implement
    await AppEnv.shared.config.tokenStore.update(access: access, refresh: refresh)
}
```

### 4.4. Pre-warm + đồng bộ timestamp

Khi `timestampConfig` được set, `ApeClient.init` **tự** fire 1 fetch detached để cache timestamp (fallback `Date()` nếu fail) — không cần gọi thủ công. Các hàm liên quan khi cần chủ động đồng bộ:

```swift
await client.refreshTimestamp()            // force re-sync (vd khi back từ background)
let ms = await client.currentTimestamp()   // đọc cache (ms); nil nếu không cấu hình timestamp
let server = try await client.serverTimestamp()   // gọi GET /api/timestamp, trả ServerTimestamp + update cache
```

### 4.5. Khôi phục phiên: `login` lần đầu vs `me()` khi đã có token

Logic bootstrap chuẩn:

```swift
func bootstrapAuth(deviceId: String) async throws -> User {
    let client = AppEnv.shared.apeClient
    await restoreSession()   // §4.3

    if await AppEnv.shared.config.tokenStore.accessToken == nil {
        // Chưa từng đăng nhập trên máy này → login bằng deviceId (no-auth, tự set tokenStore)
        let login = try await client.auth.login(deviceId: deviceId)
        keychain.save(access: login.accessToken, refresh: login.refreshToken)   // persist
    }

    do {
        // Validate token + lấy profile. SDK tự refresh-on-ERR108 1 lần nếu access hết hạn.
        return try await client.auth.me()
    } catch let ApeError.unauthorized(code) {
        // ERR15 / ERR109 → refresh token cũng hỏng. Clear + login lại từ đầu.
        await AppEnv.shared.config.tokenStore.clear()
        keychain.clear()
        let login = try await client.auth.login(deviceId: deviceId)
        keychain.save(access: login.accessToken, refresh: login.refreshToken)
        return try await client.auth.me()
    }
}
```

> **`deviceId`** nên là 1 UUID ổn định, persist Keychain (đừng dùng `identifierForVendor` đơn thuần vì nó reset khi gỡ app). `deviceId` này cũng là `appAccountToken` khi mua IAP (xem §10).
>
> **Persist token sau mỗi lần đổi:** `login` / `refresh` tự ghi `tokenStore` nhưng **không** ghi Keychain hộ bạn. Lưu lại Keychain ngay sau `login`, và trong `tokenRefresher` closure sau mỗi lần refresh thành công.

### 4.6. Gate onboarding

`user.onboardingCompletedAt == nil` → user chưa onboarding → chạy flow onboarding (§6); ngược lại vào thẳng Home.

```swift
let user = try await bootstrapAuth(deviceId: deviceId)
if user.onboardingCompletedAt == nil {
    let path = try await client.learning.onboarding(
        .init(currentCEFR: .A1, l1Language: .vi, targetLanguage: "en", userName: user.displayName ?? "")
    )
    showOnboardingResult(path)
} else {
    await loadHome()
}
```

### 4.7. Nạp dữ liệu Home

```swift
func loadHome() async throws {
    async let dashboard = client.learning.dashboard(days: 7, period: .week)
    async let resume    = client.learning.currentLesson()   // Lesson? — nil nếu chưa có bài dở
    render(try await dashboard, resumeLesson: try await resume)
}
```

### 4.8. Đồng bộ lại khi app về foreground

Sau khi app treo lâu ở background, timestamp cache có thể lệch và access token có thể hết hạn. Re-sync khi quay lại:

```swift
// SwiftUI
.onChange(of: scenePhase) { phase in
    guard phase == .active else { return }
    Task {
        await client.refreshTimestamp()
        // tuỳ chọn: validate lại phiên + refresh trạng thái Pro
        _ = try? await client.auth.me()
        _ = try? await client.subscriptions.current()
    }
}
```

> Nếu đang dở 1 màn Talk khi app vào background, nhớ gọi `talkEnd` lúc rời và `talkStart` lúc quay lại để chốt đồng hồ (xem §7 — Talk timer).

---

## 5. Auth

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

## 6. Learning — non-stream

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

// Sau khi học xong (xem §7), chấm quiz từng câu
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

## 7. Learning — stream session (SSE)

```swift
// Async/await — 3 biến thể đều build trên cùng AsyncThrowingStream gốc

// Mở turn đầu (greeting) — body rỗng
for try await event in client.learning.streamSession(conversationId: convId) {
    switch event {
    case .streamChunk(let content):
        textBuffer.append(content)
    case .lessonTurn(let payload):
        showCorrection(payload.correction)
        renderNPC(payload.npcLines)            // [NpcLine]: emotion/action/pace/emphasis
        // Mission moment: hiển thị tiêu đề mission đang tới + đánh dấu mission vừa xong
        if payload.flags.missionMoment {
            showMissionMoment(title: payload.flags.missionMomentTitle)
        }
        markCompleted(payload.flags.justCompleted)   // [String] mission IDs vừa hoàn thành turn này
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

> **`lesson_turn` fields** (`LessonTurnPayload`): `npcLines: [NpcLine]` (diễn xuất NPC), `displayMissions: [String]`, `flags.justCompleted: [String]` (mission IDs vừa xong), `flags.missionMomentTitle: String?` (tiêu đề mission moment — `nil` khi `missionMoment == false`).

### Talk timer (pause/resume)

Timer talk **bắt đầu thật sự khi user gửi message đầu tiên** qua `streamSession`. Dùng `talkEnd`/`talkStart` để pause/resume khi user rời/quay lại màn talk:

```swift
// User rời màn talk (background, chuyển màn) → PHẢI gọi để chốt giờ, tránh tính nhầm thời gian treo app
let paused = try await client.learning.talkEnd(conversationId: convId)   // running → pending

// Quay lại màn talk → resume + đồng bộ remainingSec cho đồng hồ
let resumed = try await client.learning.talkStart(conversationId: convId) // pending → running
// state: notStarted | running | pending | expired  (+ timeTalkSec / elapsedSec / remainingSec)
```

> ⚠️ **Bot độc thoại KHÔNG đốt giờ.** Chừng nào user chưa nhắn câu đầu, đồng hồ đứng yên dù bot nói nhiều lượt — chuỗi "vào lesson → bot nói → user im lặng → `talkEnd` → `talkStart`" sẽ trả `notStarted`, `remainingSec == timeTalkSec` (không phải bug). FE tự xử lý timeout-im-lặng phía client trong giai đoạn này.

---

## 8. Explore flow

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

// 5. Stream session → quiz → score — IDENTICAL với LP flow ở §7.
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

## 9. Upload qua presigned URL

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

## 10. Subscriptions

`client.subscriptions` đọc trạng thái gói và định danh email mua qua funnel (FunnelFox/Stripe).

```swift
// Trạng thái gói hiện tại — bật/tắt UI Pro
let sub = try await client.subscriptions.current()
if sub.isActive {
    showPro()
}

// Định danh email đã mua gói trên funnel (gắn gói vào tài khoản + set email cho máy)
let reg = try await client.subscriptions.stripeRegister(email: "user@example.com")
```

**`CurrentSubscription`** có 2 khối, **giờ cùng shape** (`ProviderSubscriptionBlock` — passthrough Midas):

| Khối | Gắn theo | Khi nào có dữ liệu |
|---|---|---|
| `apple` | **thiết bị** | mua IAP qua StoreKit có gắn `appAccountToken = deviceId` |
| `stripe` | **tài khoản** | sau khi `stripeRegister(email:)` định danh email |

Check "đang có gói" — đọc `currentSubscriptions` của cả 2 khối (đã gói sẵn trong `isActive`):

```swift
var hasActive: Bool {
    !(sub.apple?.currentSubscriptions ?? []).isEmpty
        || !(sub.stripe?.currentSubscriptions ?? []).isEmpty
}
// Mỗi item: ưu tiên computedStatus / isCurrentlyActive (KHÔNG dùng status — có thể stale).
// Giá Stripe tính bằng cent (999 = $9.99). Item Apple: stripe_* = null/0, currency = null.
```

> ⚠️ **Khối `apple` yêu cầu `appAccountToken = deviceId` (UUID) khi mua IAP** qua StoreKit. Thiếu token này thì Midas không biết sub thuộc thiết bị nào → khối `apple` mãi rỗng. Sau khi mua, sub hiện khi webhook Apple→Midas ngấm (vài giây) — nếu `current()` chưa thấy ngay, retry sau ít giây.

> ⚠️ **`appleRegister(originalTransactionId:)` đã DEPRECATED** — không còn cần để `current()` thấy Apple sub; chỉ cần gắn `appAccountToken` lúc mua. Method vẫn còn để tương thích ngược.

Breaking từ phiên bản này: khối `apple` đổi từ shape cũ `{hasActiveSub, isFrozen, subscription}` sang cùng shape `stripe`. Chi tiết migrate xem [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md).

---

## 11. Error model + retry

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

## 12. Test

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

## 13. Mở rộng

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

---

## 14. Release SDK lên GitHub

SDK phát hành qua **git tag semver** trên repo [Apero-Vibecode/VSL-AperoServiceKitSwift](https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift). SwiftPM resolve version trực tiếp từ tag — **không** cần thao tác gì trên trang Releases để consumer `from: "x.y.z"` hoạt động. Trang GitHub Releases chỉ dùng để gắn changelog (và đính kèm XCFramework nếu phát hành bản binary).

> Branch mặc định của repo là `develop` (xem `git status`). Tag được tạo trên commit của `develop`. Tag hiện tại mới nhất: chạy `git describe --tags --abbrev=0`.

### 14.1. Quy ước version (SemVer)

Tag dùng định dạng `MAJOR.MINOR.PATCH` **không có tiền tố `v`** (đồng nhất với các tag đã có: `0.1.0` … `0.2.0`).

| Loại thay đổi | Bump | Ví dụ |
|---|---|---|
| Breaking API (đổi/xoá signature, đổi shape DTO) | **MAJOR** | `1.0.0 → 2.0.0` |
| Thêm endpoint/field mới, backward-compatible | **MINOR** | `1.0.0 → 1.1.0` |
| Fix bug, sửa docs, không đổi API | **PATCH** | `1.0.0 → 1.0.1` |

> Bản đang ở `0.x` → API coi như chưa ổn định; vẫn nên bump MINOR cho breaking khi còn `0.x`. Ví dụ gần nhất `e545c3b refactor!: align apple subscription block...` là breaking (xem [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md)).

### 14.2. Checklist trước khi tag

```bash
# 1. Đảm bảo build + test xanh
swift build -c release
swift test

# 2. (Nếu phát hành binary) build thử XCFramework
./Scripts/build-xcframework.sh        # → build/AperoServiceKitSwift.xcframework

# 3. Cập nhật tài liệu nếu API đổi:
#    - README.md (phần liên quan)
#    - docs/SDK_CHANGES_<period>.md (ghi breaking + hướng dẫn migrate)
#    - docs/MOBILE_API_INTEGRATION_v2.md (nếu sync theo changelog API)

# 4. Commit hết thay đổi lên develop (hoặc merge PR vào develop)
git status        # phải clean trước khi tag
```

### 14.3. Tạo & push tag (cách chính — SPM source)

```bash
VERSION=0.3.0     # đổi theo SemVer ở §14.1

git checkout develop
git pull origin develop

# Annotated tag (kèm message ngắn gọn — hiện trong `git tag -n`)
git tag -a "$VERSION" -m "$VERSION — <tóm tắt thay đổi chính>"

# Push tag lên remote → SPM resolve được ngay
git push origin "$VERSION"
```

Consumer cập nhật:
```swift
.package(url: "https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift.git", from: "0.3.0")
```
Trong Xcode: **File → Packages → Update to Latest Package Versions** (hoặc đổi rule version rồi resolve lại).

> Tag đã push **không nên** sửa/đè. Nếu lỡ tag sai, tạo version mới (vd PATCH) thay vì `git tag -f` + force-push — vì SPM/Xcode của các máy đã resolve sẽ cache commit hash của tag cũ.

### 14.4. Tạo GitHub Release + changelog (khuyến nghị)

Dùng `gh` CLI để gắn release notes cho tag vừa push:

```bash
gh release create "$VERSION" \
    --repo Apero-Vibecode/VSL-AperoServiceKitSwift \
    --title "$VERSION" \
    --notes "## Thay đổi
- feat: ...
- fix: ...
- BREAKING: ... (xem docs/SDK_CHANGES_*.md)"
```

Hoặc auto-generate notes từ commit/PR giữa 2 tag:
```bash
gh release create "$VERSION" --generate-notes \
    --repo Apero-Vibecode/VSL-AperoServiceKitSwift
```

### 14.5. (Tuỳ chọn) Phát hành bản binary XCFramework

Khi muốn ship closed-source, đính kèm zip XCFramework vào release và cho consumer dùng `binaryTarget`:

```bash
# 1. Build + zip
./Scripts/build-xcframework.sh
cd build
zip -r -y AperoServiceKitSwift.xcframework.zip AperoServiceKitSwift.xcframework

# 2. Tính checksum (consumer dùng để verify)
swift package compute-checksum AperoServiceKitSwift.xcframework.zip
# → ví dụ: 9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08

# 3. Đính kèm zip vào release đã tạo ở §14.4
gh release upload "$VERSION" AperoServiceKitSwift.xcframework.zip \
    --repo Apero-Vibecode/VSL-AperoServiceKitSwift
```

Consumer dùng binary:
```swift
.binaryTarget(
    name: "AperoServiceKitSwift",
    url: "https://github.com/Apero-Vibecode/VSL-AperoServiceKitSwift/releases/download/0.3.0/AperoServiceKitSwift.xcframework.zip",
    checksum: "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
)
```

> `checksum` **phải** khớp file đã upload, nếu không SPM từ chối tải. Mỗi lần re-build XCFramework checksum sẽ đổi → cập nhật lại cả ở chỗ consumer.

### 14.6. Tóm tắt 1 phút

```bash
swift build -c release && swift test          # 1. xanh
VERSION=0.3.0
git tag -a "$VERSION" -m "$VERSION — ..."      # 2. tag
git push origin "$VERSION"                      # 3. push → SPM dùng được ngay
gh release create "$VERSION" --generate-notes   # 4. changelog (tuỳ chọn)
```

---

## Tài liệu liên quan

- [docs/MOBILE_API_INTEGRATION_v2.md](docs/MOBILE_API_INTEGRATION_v2.md) — spec API đầy đủ (nguồn sự thật cho mọi endpoint).
- [docs/SDK_CHANGES_2026-06.md](docs/SDK_CHANGES_2026-06.md) — migrate các thay đổi của phiên bản này.
- [docs/SDK_GUARD_EMPTY_QUIZ_NO_TALK.md](docs/SDK_GUARD_EMPTY_QUIZ_NO_TALK.md) — xử lý lesson không có quiz / user không nói.
- [docs/SDK_REPLAY_SELECTED_QUIZ_IDS.md](docs/SDK_REPLAY_SELECTED_QUIZ_IDS.md) — replay conversation đã kết thúc.
- [docs/Settings-FunnelFox-Email-Activation.md](docs/Settings-FunnelFox-Email-Activation.md) — luồng định danh email FunnelFox.

## License

Proprietary — Copyright © 2026 Apero. All rights reserved. Đây là phần mềm độc quyền nội bộ của Apero, **không** phải mã nguồn mở. Xem [LICENSE](LICENSE).
