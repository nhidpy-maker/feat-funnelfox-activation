# Test Flow: Login → Score (End-to-End)

> Mô tả luồng integration test `testScoreLessonOnDevServer` trong `Tests/AperoServiceKitSwiftTests/AppDemo/Home.swift`, đã verify pass trên dev server (`api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/`) với `deviceId = "quanta"`.

## Tổng quan

Toàn bộ luồng gồm **8 endpoint** được gọi tuần tự, từ login → list lessons → speaking session SSE → quiz → finalize score.

```
Login ─► List Lessons ─► Create Conv ─► Stream Session (loop) ─► Quiz List ─► Quiz Detail+Eval (loop) ─► Score
```

Base URL test: `https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/`

---

## Step-by-step flow

### Bước 1 — Login

**Endpoint:** `POST /auth/login`

**Request body:**
```json
{ "deviceId": "quanta" }
```

**Response:** `accessToken`, `refreshToken`, `user{...}`

Sau login, SDK tự inject `Authorization: Bearer <accessToken>` cho mọi request tiếp theo qua `tokenStore`.

**Code:**
```swift
let resp = try await client.auth.login(deviceId: "quanta")
```

---

### Bước 2 — List Lessons

**Endpoint:** `GET /learning/lessons?page=1&limit=10`

**Mục đích:** Tìm lesson hiện tại (status `AVAILABLE`) để học. Server cũng trả các lesson `UPCOMING` để verify unlock sau khi score.

**Code:**
```swift
let page = try await client.learning.listLessons()
let lesson = page.data.first { $0.status == .available }
```

---

### Bước 3 — Create Conversation

**Endpoint:** `POST /conversations`

**Request body:**
```json
{ "lessonId": "<lesson.id (UUID)>" }
```

**Response:** `{ id: <conversationId>, lessonId, providerThreadId, ... }`

**Code:**
```swift
let conv = try await client.learning.createConversation(lessonId: lesson.id)
```

---

### Bước 4 — Stream Speaking Session (SSE, loop nhiều turn)

**Endpoint:** `POST /learning/session/:conversationId` (SSE — `Accept: text/event-stream`)

**Request body theo turn:**
- Turn 0 (opening): body rỗng `{}` — bot khởi động lesson
- Turn 1+: `{ "message": "<reply>" }` — user trả lời (test echo lại `hint` từ turn trước)

**SSE events nhận được:**
| Event | Khi nào |
|---|---|
| `stream_chunk` | text streaming từng chunk |
| `lesson_turn` | bot turn full payload (`botText`, `hint`, `flags`, `progress`, `npcLines`, ...) |
| `tts_ready` | audio URL của bot turn sẵn sàng |
| `tts_error` / `tts_timeout` | TTS lỗi (non-fatal) |
| `stream_end` | turn kết thúc — có `isFinished`, `selectedQuizIds` |

**Loop điều kiện dừng:** `flags.isFinished == true` (hoặc `stream_end.isFinished`). Test cap `maxTurns = 30`.

Run thực tế (lesson.037): **9 turns** mới kết thúc. Server return 5 `selectedQuizIds`.

**Code:**
```swift
for try await event in client.learning.streamSession(conversationId: conv.id, turn: turn) {
    // process event
}
```

---

### Bước 5 — Quiz List

**Endpoint:** `GET /learning/session/:conversationId/quizzes`

**Mục đích:** Lấy danh sách quiz đầy đủ (count phải khớp `selectedQuizIds` từ stream_end).

**Code:**
```swift
let quizzes = try await client.learning.quizList(conversationId: conv.id)
```

---

### Bước 6 — Quiz Detail + Eval (loop từng quiz)

**⚠️ Bắt buộc gọi đôi:** `quizDetail` TRƯỚC để server start timer per-quiz; nếu skip thì `quizEval` trả `ERR100 "Quiz not started"`.

**6a — Quiz Detail:** `GET /learning/session/:conversationId/quizzes/:quizId`

**Code:**
```swift
let detail = try await client.learning.quizDetail(conversationId: conv.id, quizId: quiz.id)
```

**6b — Quiz Eval:** `POST /learning/session/:conversationId/quiz-eval`

**Request body:**
```json
{ "quizId": "<id>", "userAnswer": { "index": 1 } }   // MCQ
// hoặc { "userAnswer": { "text": "..." } } cho READ_ALOUD/SENTENCE_BUILD
```

**Response:** `{ score, feedback, quizCompleted, quizTotal, allQuizCompleted, ... }`

Loop cho đến khi `allQuizCompleted == true`. Run thực tế: **5 quiz submitted**.

**Code:**
```swift
let resp = try await client.learning.quizEval(
    conversationId: conv.id,
    request: QuizEvalRequest(quizId: detail.id, userAnswer: makeUserAnswer(for: detail))
)
```

---

### Bước 7 — Score Lesson (finalize)

**Endpoint:** `POST /learning/session/:conversationId/score` (HTTP 201, no body)

**Response:** `LessonScore` với:
- `scores`: `VScore`, `PScore`, `MScore`, `LScore` (Double, có thể decimal vd 33.33)
- `dims`: D1..D6 với sub-scores (D1a/b/c, D2a/b/c, D3a/b, ...)
- `vocabScores`, `phraseScores`, `missionScores`
- `weakestDim`, `weakestSubDim`, `topTip`, `summary[]`

Side effect: server unlock lesson kế tiếp (chuyển từ `UPCOMING` → `AVAILABLE`).

**Code:**
```swift
let score = try await client.learning.scoreLesson(conversationId: conv.id)
```

**Sample output (test run):**
```
VScore: 60.0   PScore: 33.33   MScore: 83.33   LScore: 65.0
D1: 0.0   D2: 87.0   D3: 75.0   D4: 75.0   D5: 87.0   D6: 100.0
Weakest: D4 / D4a
→ lesson.037 → COMPLETED
→ lesson.007 → AVAILABLE (vừa unlock)
```

---

## So sánh với `docs/mapping.md`

| # | Bước | Endpoint test thực gọi | mapping.md | Khớp? |
|---|---|---|---|---|
| 1 | Login | `POST /auth/login` | _(không liệt kê)_ | ⚠️ mapping thiếu |
| 2 | List lessons | `GET /learning/lessons?page=&limit=` | API 5.2 `GET /learning/lessons?page=1&limit=10` | ✅ |
| 3 | Create conv | `POST /conversations` | API 5.4 Step 6.1 `POST /conversations` | ✅ |
| 4 | Stream session | `POST /learning/session/:conversationId` (SSE) | API 5.4 Step 6.2 `POST /learning/session/:conversationId` | ✅ |
| 5 | Quiz list | `GET /learning/session/:conversationId/quizzes` | _(không liệt kê — mapping chỉ có quiz detail)_ | ⚠️ mapping thiếu |
| 6a | Quiz detail | `GET /learning/session/:conversationId/quizzes/:quizId` | API 5.6 Step 7.1 (giống) | ✅ |
| 6b | Quiz eval | `POST /learning/session/:conversationId/quiz-eval` | API 5.7 Step 7.2 (giống) | ✅ |
| 7 | Score lesson | `POST /learning/session/:conversationId/score` | API 5.8 `POST /learning/lessons/:lessonId/scores` | ❌ **PATH KHÁC** |

### Các điểm KHÔNG khớp

#### 1. Login API thiếu trong mapping.md
mapping.md bắt đầu từ onboarding (API 5.1), không đề cập `POST /auth/login`. Nhưng client thực tế **phải** login trước để có access token cho tất cả endpoint sau.

→ **Đề xuất:** BE bổ sung section "0. Auth" với `POST /auth/login`, `POST /auth/refresh` vào mapping.md.

#### 2. Quiz List endpoint thiếu
mapping.md chỉ có:
- **API 5.6** `GET .../quizzes/:quizId` (detail)

Nhưng client cần **list trước** rồi mới detail từng quiz:
- `GET /learning/session/:convId/quizzes` (không có ID — trả full list)

→ **Đề xuất:** BE thêm endpoint này vào mapping.md (vd API 5.5 hoặc 5.6a).

#### 3. Score endpoint path KHÔNG match ⚠️
- **mapping.md API 5.8:** `POST /learning/lessons/:lessonId/scores`
- **Server thực tế (verified):** `POST /learning/session/:conversationId/score`

Khác cả 3 yếu tố:
- Path root: `learning/lessons/:lessonId` vs `learning/session/:conversationId`
- ID: `lessonId` (UUID) vs `conversationId` (UUID)
- Plural: `/scores` vs `/score`

Path trong mapping.md đang verify FAIL trên dev server (test SDK gọi đúng path mới → 200 OK).

→ **Đề xuất:** BE cập nhật mapping.md API 5.8 thành `POST /learning/session/:conversationId/score`. SDK đã đúng.

### Field-level mismatch đáng lưu ý

- `LessonScore.lessonId`: server trả **lessonRef** (vd `"lesson.037"`), không phải UUID. Nhưng tên field lại là `lessonId` → dễ gây hiểu nhầm. Nên đổi thành `lessonRef` hoặc document rõ trong spec.
- `scores.MScore`, `scores.LScore`: server trả **decimal** (vd `83.33`, `69.17`), không phải Int. SDK đã sửa thành `Double`.
- SSE event `lesson_turn` có **2 variant**: bot-turn thường (đầy đủ `botText`, `hint`, `progress`, ...) và terminal-turn (chỉ `flags.isFinished + selectedQuizIds + reason`). Mapping.md chưa document variant thứ 2.

---

## Tổng kết

**Luồng test (`testScoreLessonOnDevServer`)** chạy được end-to-end (95.8s, deviceId `quanta`, lesson.037 → completed, lesson.007 → unlocked).

**6/8 endpoint khớp với mapping.md.** Có 1 path sai (score) và 2 endpoint thiếu (login, quiz list). Khi BE update mapping.md theo các đề xuất ở trên, document sẽ phản ánh đúng API thực tế.
