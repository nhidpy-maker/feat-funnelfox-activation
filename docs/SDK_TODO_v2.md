# SDK TODO — Đối chiếu với `MOBILE_API_INTEGRATION_v2.md`

> Checklist các phần còn thiếu / chưa đủ trong `AperoServiceKitSwift` so với spec v2.
> Cập nhật ngày: 2026-05-26.

---

## 1. Auth / User Profile

- [x] **PATCH `/v1/auth/me`** — Update User Profile (§12)
  - [x] Thêm model `UpdateProfileRequest` (`displayName`, `avatar`, `nativeLocale`, `timezone`, `email` — tất cả optional, encode bỏ qua nil)
  - [x] Thêm `AuthService.updateProfile(_:)` trả `User`
  - [x] Map lỗi: `ERR16` (nativeLocale invalid), `ERR111` (email conflict) — qua `ApeError.api(...)` (đã có sẵn)
  - [x] Unit test với `URLProtocol` mock (3 case: golden / ERR16 / ERR111)

- [x] **Mở rộng model `User` cho `GET /auth/me` v2** (§10) — đã có sẵn từ trước
  - [x] `weeklyLessonsCompleted`, `lwRequired`, `email`, `avatar`, `timezone`, `updatedAt`, `deletedAt`
  - [x] `learningPath` (reuse `OnboardingResponse` types), `onboardingData`, `pathVersion`, `tokenVersion`
  - [ ] `overallScoreCache` / `metadata` — chủ đích **không model** (shape chưa stable). Caller cần dùng có thể decode raw.

---

## 2. Explore Flow (§11) — Hoàn toàn mới

- [x] **Tạo `ExploreService`** trong `Core/ExploreService.swift`
- [x] **Models** trong `Models/Explore/Explore.swift`:
  - [x] `ExploreContext` (`id`, `slug`, `name`, `order`, `thumbnailUrl`, `topicCount`, `progressPercent`)
  - [x] `ExploreTopic` (`id`, `slug`, `name`, `order`, `progressPercent`, `scenarios[]`)
  - [x] `ExploreScenario` (`id`, `title`, `description`, `backgroundImg`, `completedCount`, `totalCount`, `progressPercent`, `state`, `availableLessons[]`)
  - [x] `ExploreAvailableLesson` (`lessonId`, `cefr` reuse `CEFRLevel`, `cefrOrder`, `done`, `recommended`)
  - [x] Enum `ExploreScenarioState` = `start | resume | start_over`

- [x] **Endpoints**:
  - [x] `GET /v1/explore/contexts` → `[ExploreContext]`
  - [x] `GET /v1/explore/contexts/:contextId/topics?level=` → `[ExploreTopic]` (param `level: CEFRLevel?`, omit query khi nil)
  - [x] `POST /v1/explore/scenarios/:scenarioId/reset` → `ExploreResetResponse`

- [x] **Mở rộng `LearningService.createConversation`**:
  - [x] Thêm param `source: ConversationSource? = nil` (`.lp` / `.explore`) — backward-compatible
  - [x] Thêm param `title: String? = nil`
  - [x] `CreateConversationRequest` chuyển sang `Encodable` only + custom `encode(to:)` dùng `encodeIfPresent`

- [x] Wired vào `ApeClient.explore` + unit test (7 ExploreServiceTests + 1 createConversation test, all pass)

---

## 3. API Signature (§9)

- [x] **RSA-PKCS1 signature helper built-in**
  - [x] Util `SignatureBuilder.rsaPKCS1(apiKey:publicKeyPEM:timestamp:nonce:)` → `String`
  - [x] Hỗ trợ load `SecKey` từ PEM string (strip header/footer + SPKI/X.509 wrapper)
  - [x] Hỗ trợ cả 2 payload format: `{ts}@@@{apiKey}` và `{ts}@@@{apiKey}@@@{nonce}`

- [x] **Mở rộng signature API qua `SigningConfig`**
  - [x] Thêm struct `SigningConfig(publicKeyPEM:, nonceProvider:)` — caller chỉ cần PEM + tuỳ chọn nonce generator
  - [x] `NonceProvider` closure (mặc định `SignatureBuilder.defaultNonce()` — 24-char alphanumeric)
  - [x] `SignatureProvider` closure cũ giữ lại làm fallback (backward-compat); `signingConfig` có precedence cao hơn
  - [x] SDK tự build chữ ký mỗi request qua `buildHeaders` khi `signingConfig != nil` + `apiKey != nil`

- [x] **Public `serverTimestamp()` API** (§9.5)
  - [x] `ApeClient.serverTimestamp() async throws -> ServerTimestamp` (`{ timestamp: Int64, timestampIso: String }`)
  - [x] Gọi `GET /api/timestamp` (không cần signature/auth — `TimestampManager.fetchServerTimestamp`)
  - [x] Tích hợp `HTTPClient.withTimestampRetry` để auto-resync + retry 1 lần khi nhận `ERR05`

---

## 4. Error Mapping (§3)

- [x] **Bổ sung case cho `ApeError`** (đã có sẵn trong `ApeErrorCode`)
  - [x] `ERR105` — quiz time expired (HTTP 408) — test: `ServiceTests.testQuizEvalTimeExpiredMapsToERR105`
  - [x] `ERR111` — resource conflict (HTTP 409) — test: `AuthServiceTests.testUpdateProfileEmailConflictThrowsERR111`
  - [x] `ERR107` — forbidden / lesson LOCKED (HTTP 403) — test: `ServiceTests.testLessonLockedMapsToERR107`
  - [x] Verify mapping 1–1 với bảng error codes của doc (`MOBILE_API_INTEGRATION_v2.md` §3) — đầy đủ

---

## 5. Score / Conversation Response v2

- [x] **Verify `LessonScore` model bao gồm wrapper mới** (§5.8)
  - [x] `lessonScore` / `lesson` / `nextLesson` — đã implement sẵn trong `Models/Learning/Score.swift`
  - [x] Test case `nextLesson == null` — `ServiceTests.testScoreLessonAcceptsNullNextLesson`

---

## 6. Tài liệu & DX

- [x] Cập nhật README / sample code minh hoạ Explore flow — `README.md` §7 (Explore flow)
- [x] Thêm doc comment Vietnamese cho các type mới — đã có sẵn trong `Models/Explore/Explore.swift`, `Core/ExploreService.swift`, `Core/SignatureBuilder.swift`, `Models/ServerTimestamp.swift`, `LearningService.createConversation` (tham số `source`/`title`)
- [x] Migration note `createConversation` — `docs/MOBILE_MIGRATION_CREATE_CONVERSATION_v2.md` (backward-compatible, không breaking)

---

## Đã có (không cần làm) — tham khảo

§4 Auth login/refresh/me/logout · §5.1 Onboarding · §5.2 List Lessons · §5.3 Lesson Detail · §5.4 Session SSE (`message` + `audioUrl`) · §5.5 Quiz List · §5.6 Quiz Detail · §5.7 Quiz Eval · §5.8 Score Lesson (core) · §5.10 Lesson Stats · §5.11 Current Lesson · §5.12 Dashboard · §5.13 Lesson Score History · §5.14 List Messages · §6 Upload presigned + uploadAudio/uploadFile · §1 Global headers (App-name, x-api-bundleid, x-api-timestamp, x-api-signature qua provider closure).
