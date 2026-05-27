# Explore Flow — Mapping API ↔ Hàm SDK (Mobile)

Tài liệu này map từng đầu API trong **Explore Flow** (§11 của `MOBILE_API_INTEGRATION_v2.md`) sang hàm tương ứng của `AperoServiceKitSwift` mà mobile cần gọi.

Mọi service truy cập qua một instance `ApeClient`:

```swift
let client = ApeClient(/* config */)
// client.explore   -> ExploreService
// client.learning  -> LearningService  (session/quiz/score + conversations)
```

---

## Bảng tổng hợp

| # | API trong docs | Hàm SDK cần gọi | Service |
|---|----------------|-----------------|---------|
| 1 | `GET /api/v1/explore/contexts` | `listContexts()` | `client.explore` |
| 2 | `GET /api/v1/explore/contexts/:contextId/topics` | `listTopics(contextId:level:)` | `client.explore` |
| 2.5 | `GET /api/v1/learning/lessons/:lessonId?source=explore` | `lessonDetail(id:source:)` | `client.learning` |
| 3 | `POST /api/v1/conversations { source:"EXPLORE", lessonId }` | `createConversation(lessonId:source:title:)` | `client.learning` |
| 4 | `GET /api/v1/stream/:conversationId` — Talk (SSE) | `streamSession(conversationId:turn:)` | `client.learning` |
| 5 | `GET /api/v1/stream/:conversationId` — Quiz (SSE) | `streamSession(conversationId:turn:)` + `quizEval(conversationId:request:)` | `client.learning` |
| 6 | `POST /api/v1/session/:conversationId/score` | `scoreLesson(conversationId:)` | `client.learning` |
| 7 | `POST /api/v1/explore/scenarios/:scenarioId/reset` | `resetScenario(scenarioId:)` | `client.explore` |

> ⚠️ **Lưu ý về path**: docs §11 viết tắt `GET /stream/:id` và `POST /session/:id/score`, nhưng SDK gọi đúng path đầy đủ của LP pipeline: `POST /learning/session/:id` (SSE) và `POST /learning/session/:id/score`. Backend tự phân biệt LP vs Explore qua `conversationId` của conversation đã tạo với `source: "EXPLORE"` — client không cần làm gì khác.

---

## Chi tiết từng bước

### 1. Chọn context — `GET /api/v1/explore/contexts`

```swift
let contexts: [ExploreContext] = try await client.explore.listContexts()
```

- Cần auth. Trả `400 (ERR100)` nếu user chưa set `targetLanguageId`.

---

### 2. Chọn scenario + level — `GET /api/v1/explore/contexts/:contextId/topics`

```swift
// Lấy toàn bộ level
let topics = try await client.explore.listTopics(contextId: context.id)

// Hoặc filter theo 1 level (A1...C2). A0 không được Explore hỗ trợ.
let topicsB1 = try await client.explore.listTopics(contextId: context.id, level: .b1)
```

- Mỗi `scenario` có `availableLessons[]`; lấy `lessonId` của level user chọn cho bước 2.5.

---

### 2.5. Fetch lesson detail — `GET /api/v1/learning/lessons/:lessonId?source=explore`

```swift
let detail = try await client.learning.lessonDetail(id: selectedLesson.lessonId, source: .explore)
```

- `source: .explore` **bắt buộc** trong Explore flow — bypass LP lock check.
- Thiếu param này sẽ nhận `403 ERR107` nếu lesson đang `LOCKED`/`UPCOMING` trong learning path.

---

### 3. Tạo session Explore — `POST /api/v1/conversations`

```swift
let conv = try await client.learning.createConversation(
    lessonId: selectedLesson.lessonId,
    source: .explore                       // <- bắt buộc cho Explore
)
let conversationId = conv.id               // dùng cho mọi bước sau
```

- `source: .explore` encode thành `"EXPLORE"`. Bỏ qua → server hiểu là LP.

---

### 4. Talk (SSE) — `GET /api/v1/stream/:conversationId`

```swift
// Lượt mở màn: body rỗng, AI chào trước
for try await event in client.learning.streamSession(conversationId: conversationId) {
    handle(event)
}

// Lượt user trả lời (kèm audio để chấm phát âm nếu có)
let turn = SessionTurnRequest(message: "I worked at ABC Corp for 2 years.",
                              audioUrl: "uploads/recording.mp3")
for try await event in client.learning.streamSession(conversationId: conversationId, turn: turn) {
    handle(event)
}
```

- Lặp gửi lượt cho đến khi nhận `stream_end` với `isFinished == true`.
- Bản closure: `streamSession(conversationId:turn:onEvent:onComplete:)` trả `StreamTask` để `.cancel()`.
- Bản Combine: `streamSessionPublisher(conversationId:turn:)`.

---

### 5. Quiz (SSE) — `GET /api/v1/stream/:conversationId`

Quiz dùng chung stream endpoint, sau đó chấm từng quiz:

```swift
// (tuỳ flow) lấy danh sách quiz LLM đã chọn
let quizzes = try await client.learning.quizList(conversationId: conversationId)

// Mở chi tiết 1 quiz (lưu ý: gọi quizDetail sẽ start timer server-side)
let detail = try await client.learning.quizDetail(conversationId: conversationId, quizId: quiz.id)

// Nộp đáp án từng quiz
let res = try await client.learning.quizEval(
    conversationId: conversationId,
    request: QuizEvalRequest(/* quizId + answer */)
)
// Khi res.allQuizCompleted == true -> sang bước 6
```

---

### 6. Chấm điểm + lưu completion — `POST /api/v1/session/:conversationId/score`

```swift
let score = try await client.learning.scoreLesson(conversationId: conversationId)
```

- Hoạt động cho cả LP và Explore.
- **Explore**: score trả về bình thường nhưng **không lưu DB**; `ExploreCompletion` được server ghi **tự động** khi call này thành công. Client **không** cần gọi thêm API completion nào.

---

### 7. (Optional) Reset progress — `POST /api/v1/explore/scenarios/:scenarioId/reset`

```swift
let result = try await client.explore.resetScenario(scenarioId: scenario.id)
// result.success == true
```

- `404 (ERR24)` nếu `scenarioId` không tồn tại.
- `400` nếu đang có session chưa hoàn thành thuộc scenario này.

---

## Luồng gọi tối thiểu (pseudocode)

```swift
// 1–2: duyệt
let contexts = try await client.explore.listContexts()
let topics   = try await client.explore.listTopics(contextId: contexts[0].id, level: .b1)
let lessonId = topics[0].scenarios[0].availableLessons.first { $0.recommended }!.lessonId

// 2.5: fetch lesson detail (bypass LP lock)
let detail = try await client.learning.lessonDetail(id: lessonId, source: .explore)

// 3: tạo session Explore
let conv = try await client.learning.createConversation(lessonId: lessonId, source: .explore)

// 4: Talk đến khi isFinished
for try await event in client.learning.streamSession(conversationId: conv.id) { /* ... */ }

// 5: Quiz
let res = try await client.learning.quizEval(conversationId: conv.id, request: req)

// 6: Score (ExploreCompletion lưu tự động)
let score = try await client.learning.scoreLesson(conversationId: conv.id)

// 7: (optional) reset
_ = try await client.explore.resetScenario(scenarioId: topics[0].scenarios[0].id)
```
