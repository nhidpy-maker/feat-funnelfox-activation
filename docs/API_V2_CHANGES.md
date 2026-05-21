# API v2 vs SDK — Tracking các thay đổi

> So sánh `docs/MOBILE_API_INTEGRATION.md` (v1, SDK hiện tại) ↔ `docs/MOBILE_API_INTEGRATION_v2.md` (v2, target).
> Mọi field/endpoint không liệt kê ở đây = không đổi.

---

## 0. Tổng quan

| Mục | v1 | v2 |
|---|---|---|
| Base URL | `https://api-chatbot-ai-iip505.dev.aperogroup.ai/` | Không đổi |
| Envelope success | `{statusCode, message, data, timestamp, path, traceId}` | Không đổi |
| Envelope error | `{statusCode, message, errorCode, timestamp, path, correlationId}` | Không đổi |
| Naming convention trong `data` | Mix snake_case + camelCase | **Toàn bộ camelCase** |
| Signature headers | Đã document, chưa enforce | Đã document chi tiết RSA-PKCS1, có endpoint `/api/timestamp` clock sync |
| Lesson generation | Onboarding sinh 3 lessons (1 AVAILABLE, 2 LOCKED) | Onboarding sinh 3 lessons (1 AVAILABLE, 2 UPCOMING), pre-load nội dung; sau đó N+3 generate trong background |

---

## 1. Bảng endpoint — Thêm / Bỏ / Đổi

| Endpoint | Trạng thái | Ghi chú |
|---|---|---|
| `POST /auth/login` | Giữ nguyên | — |
| `POST /auth/refresh` | Giữ nguyên | — |
| `GET /auth/me` | Giữ nguyên | — |
| `POST /auth/logout` | Giữ nguyên | — |
| `POST /learning/onboarding` | **Đổi shape** | Thêm 2 field required (`l1_language`, `targetLanguage`); response từ `null` → full learning path |
| `GET /learning/lessons` | **Đổi shape** | Thêm pagination `?page&limit`; thêm `missions[].introAudioUrl`; status enum thêm `UPCOMING` |
| `GET /learning/lessons/:id` | **Đổi shape** | Flow 2 lần gọi (trước/sau session); thêm nhiều audioUrl; `prompt` nullable; `word_given` → `wordGiven` |
| `GET /learning/lessons/:id/scores` | Giữ nguyên | — |
| `POST /conversations` | **Đổi shape** | HTTP 200 → **201**; response mở rộng |
| `POST /learning/session/:convId` (SSE) | **Đổi shape** | Toàn bộ payload camelCase; `audioUrl` giờ full HTTPS URL; thêm `stream_end.reason` optional |
| `POST /learning/session/:convId/quiz-eval` | **Đổi shape** | Body + response camelCase; thêm `quizCompleted/quizTotal/allQuizCompleted` |
| `POST /learning/session/:convId/score` | **Đổi shape** | Sub-dims D1a/D1b/…, thêm `V/P/M/LScore`, `weakestDim`; wrap key `lesson_score` → `lessonScore` |
| `GET /upload/presigned-url` | Giữ nguyên | — |
| `POST /learning/session/:convId/timeout` | **❌ BỎ** | Không còn — `stream_end` tự gửi `reason: "timeout"` |
| `POST /learning/session/overall` | **❌ BỎ** | Overall score giờ tính tự động, expose qua `/dashboard.overallScore` |
| `GET /learning/progress` | **❌ BỎ (rename)** | Đổi tên thành `GET /learning/lesson-stats` (shape gần giống) |
| `GET /learning/rolling-score` | **❌ BỎ** | Subsume vào `/dashboard.qualityScore` + `/dashboard.overallScore` |
| `GET /learning/dashboard` | **🆕 MỚI** | Home screen: status, qualityScore chart, learningTime chart, overallScore |
| `GET /learning/current-lesson` | **🆕 MỚI** | Lesson đang/sắp học để hiển thị nút "Continue" |
| `GET /learning/lesson-stats` | **🆕 MỚI** | Replace `/learning/progress` |
| `GET /learning/session/:convId/quizzes` | **🆕 MỚI** | List quiz LLM đã chọn (= `selectedQuizIds` từ SSE) |
| `GET /learning/session/:convId/quizzes/:quizId` | **🆕 MỚI** | Quiz detail; **gọi lần đầu sẽ start per-quiz timer server-side** |
| `GET /api/timestamp` | **🆕 MỚI** | Clock sync (không cần signature) |

---

## 2. Authentication

Không thay đổi. SDK không cần update.

---

## 3. Onboarding — `POST /learning/onboarding`

### 3.1 Request body — field mới

| Field | v1 | v2 |
|---|---|---|
| `l1_language` | Optional | **Required** |
| `targetLanguage` | (không có) | **Required** — ISO code `"en"`, `"ja"`, `"ko"`, `"zh"` |
| `current_cefr` enum | `A1` → `C2` | **`A0` → `C2`** (thêm A0) |
| `target_cefr` enum | `A1` → `C2` | `A0` → `C2` |

### 3.2 Response

**v1**: `data: null` (không trả gì).

**v2**: trả full learning path:

```json
{
  "data": {
    "user": { "name", "currentCefr", "targetCefr", "goal", "deadline", "deadlineWeeks", "l1Language", "targetLanguage", "studyDaysPerWeek", "lwRequired" },
    "totalLessonsToTarget": 30,
    "totalLessonsJourney": 150,
    "lwRequired": 3,
    "lessonsPerDay": 1,
    "selectedContexts": ["Work", "Technology"],
    "pace": "normal",
    "levelDistribution": { "B1": 11, "B2": 10, "C1": 9 },
    "lessons": [{ "order", "lessonRef", "lessonId", "level", "phase", "context", "topic", "scenarioTitle", "backgroundScenario" }, ...],
    "checkpoints": [{ "atLesson", "type", "message" }, ...],
    "first3Details": [{ "order", "lessonRef", "setup", "level", "scenarioTitle", "scenarioDescription", "timeTalk", "timeQuiz", "contextName", "topicName", "introLesson", "missions": [{missionRef, title, intro, order}], "vocabularies": [{vocabRef, vocabularyDisplay, wordType, definitionTarget, phonetic, definitionNative, audioUrl}], "phrases": [{phraseRef, text, meaningTarget, meaningNative, context, phraseAudio}] }, ...]
  }
}
```

> Lưu ý: shape của `vocabularies`/`phrases` trong `first3Details` **khác** với `vocabulary`/`phrases` trong `GET /learning/lessons/:id` (vd: dùng `vocabRef` thay vì `id`, có thêm `definitionNative`/`meaningNative`).

### 3.3 Impact lên SDK

- `CEFRLevel` enum: thêm `case A0`.
- `OnboardingRequest`: `l1Language` thành non-optional; thêm field `targetLanguage: String` (required).
- `LearningService.onboarding(_:)`: đổi return từ `Void` → `OnboardingResponse`.
- Tạo file mới `Models/Learning/OnboardingResponse.swift`.

---

## 4. List Lessons — `GET /learning/lessons`

### 4.1 Pagination

**v1**: không có query, server trả thẳng `data: [Lesson]`.

**v2**: `?page=1&limit=10`. Response shape:

```json
{
  "data": {
    "data": [ ...lessons ],
    "total": 4,
    "page": 1,
    "limit": 10
  }
}
```

> SDK hiện đã có struct `PaginatedData<T>` internal nên đã handle envelope này. Cần expose `total/page/limit` ra ngoài và cho phép caller truyền `page`, `limit`.

### 4.2 Field mới

| Field | v1 | v2 |
|---|---|---|
| `missions[].introAudioUrl` | (không có) | `string \| null` |
| `status` enum | `AVAILABLE / LOCKED / COMPLETED` | thêm **`UPCOMING`** (chính thức) |

### 4.3 Impact lên SDK

- `Mission`: thêm `introAudioUrl: String?`.
- `LessonStatus`: đã có `upcoming` rồi ✓.
- `LearningService.listLessons`: nhận `page: Int = 1`, `limit: Int = 10`; trả type mới `PaginatedLessons` (public) thay vì `[Lesson]`.

---

## 5. Lesson Detail — `GET /learning/lessons/:id`

### 5.1 Field mới / thay đổi

| Field | v1 | v2 |
|---|---|---|
| `introAudioUrl` (top-level) | (không có) | `string \| null` (TTS của `intro`) |
| `missions[].introAudioUrl` | (không có) | `string \| null` |
| `vocabulary[].audioUrl` | (không có) | `string \| null` |
| `questions[].prompt` | `string` | `string \| null` (nullable cho READ_ALOUD / SENTENCE_BUILD) |
| `SENTENCE_BUILD` payload | `word_given` (snake_case) | **`wordGiven`** (camelCase) |
| `questions[].id` | UUID | **quiz ref** (vd `"quiz.001"`) — khớp 1:1 với `selectedQuizIds` từ SSE |

### 5.2 Flow 2 lần gọi (mới)

| Khi gọi | `questions` |
|---|---|
| Trước `streamSession` | `[]` (chưa được LLM chọn) |
| Sau `stream_end` với `isFinished: true` | Có dữ liệu (LLM đã chọn xong) |

### 5.3 Impact lên SDK

- `Vocabulary`: thêm `audioUrl: String?`.
- `Mission`: thêm `introAudioUrl: String?` (đã list ở §4.3).
- `LessonDetail`: thêm `introAudioUrl: String?`.
- `Question.prompt`: đổi thành `String?`.
- `Question.payload` (SentenceBuildPayload): đổi key encode/decode từ `word_given` → `wordGiven`.

---

## 6. Conversation — `POST /conversations`

### 6.1 Response

**v1**: HTTP 200, `data: { id, ... }` (SDK chỉ dùng `id`).

**v2**: HTTP **201**, `data: { id, title, lessonId, providerThreadId, userId, createdAt, updatedAt }`.

### 6.2 Impact lên SDK

- `CreateConversationResponse`: thêm các field mới (giữ `id` là main).
- HTTPClient hiện tại validate `200..<300` → đã accept 201 ✓.

---

## 7. Session SSE — `POST /learning/session/:convId`

### 7.1 `lesson_turn` payload — toàn bộ snake_case → camelCase

| v1 (JSON) | v2 (JSON) |
|---|---|
| `bot_text` | `botText` |
| `npc_lines` | `npcLines` |
| `display_missions` | `displayMissions` |
| `selected_quiz_ids` | `selectedQuizIds` |
| `flags.is_finished` | `flags.isFinished` |
| `flags.mission_moment` | `flags.missionMoment` |
| `flags.just_completed` | `flags.justCompleted` |
| `progress.completed/total` | giữ nguyên |
| `phase` | giữ nguyên |
| `correction`, `hint`, `situation` | giữ nguyên |

### 7.2 `stream_end` payload

| Field | v1 | v2 |
|---|---|---|
| `text` | `text` | `text` |
| `audioUrl` | **relative S3 key** (cần prepend CDN base) | **full HTTPS URL** |
| `is_finished` (JSON) | `is_finished` | **`isFinished`** |
| `selected_quiz_ids` (JSON) | `selected_quiz_ids` | **`selectedQuizIds`** |
| `reason` | (không có) | optional `"timeout"` khi `timeTalk` hết hạn |

### 7.3 `tts_ready` payload

| Field | v1 | v2 |
|---|---|---|
| `audioUrl` | relative S3 key | **full HTTPS URL** |

### 7.4 Impact lên SDK

- `LessonTurnFlags.CodingKeys`: bỏ snake_case mapping (Swift names == JSON names).
- `LessonTurnPayload.CodingKeys`: chỉ giữ snake_case map cho `bot_text`/… nhưng đổi value sang camelCase.
- `LearningSSEParser.parse("stream_end")`: thêm field `reason`, đổi CodingKeys `is_finished` → `isFinished`, `selected_quiz_ids` → `selectedQuizIds`.
- `LearningStreamEvent.streamEnd`: thêm associated value `reason: String?`.
- Docstring `ttsReady` / `streamEnd`: bỏ note "prepend CDN base" — giờ là full URL.

---

## 8. Quiz endpoints

### 8.1 `GET /learning/session/:convId/quizzes` — MỚI

List quiz LLM đã chọn cho conversation hiện tại. Trả `[Question]` (cùng shape với `LessonDetail.questions`).

### 8.2 `GET /learning/session/:convId/quizzes/:quizId` — MỚI

Trả 1 quiz. **Gọi lần đầu sẽ start timer per-quiz server-side** — sau đó `quiz-eval` sẽ fail 408 nếu hết `quizTime`.

### 8.3 `POST /learning/session/:convId/quiz-eval` — Đổi shape

| Field | v1 (JSON) | v2 (JSON) |
|---|---|---|
| Request `quiz_id` | `quiz_id` | **`quizId`** |
| Request `user_answer` | `user_answer` | **`userAnswer`** |
| Response `quiz_id` | `quiz_id` | **`quizId`** |
| Response `quiz_type` | `quiz_type` | **`quizType`** |
| Response `score` / `feedback` | giữ nguyên | giữ nguyên |
| Response `quizCompleted` | (không có) | int — đã trả lời |
| Response `quizTotal` | (không có) | int — tổng quiz |
| Response `allQuizCompleted` | (không có) | bool — call `/score` khi true |

### 8.4 Error code mới

| HTTP | errorCode | Trigger |
|---|---|---|
| 408 | `ERR105` | Quiz timer (`quizTime`) hết hạn |
| 409 | `ERR111` | Quiz đã trả lời (đã có ở v1) |
| 400 | `ERR100` | Chưa gọi GET detail trước (quiz chưa start) |

### 8.5 Impact lên SDK

- `QuizEvalRequest.CodingKeys`: `quizId/userAnswer` (camelCase JSON).
- `QuizEvalResponse`: thêm 3 field; CodingKeys camelCase.
- **Xóa**: `TimeoutType`, `TimeoutRequest`, `TimeoutResponse` (endpoint /timeout gone).
- `LearningService`: thêm `quizList(conversationId:)`, `quizDetail(conversationId:, quizId:)`; xóa `sessionTimeout(...)`.

---

## 9. Score Lesson — `POST /learning/session/:convId/score`

### 9.1 Response shape — thay đổi lớn

**v1**:
```json
{
  "data": {
    "lesson_score": {
      "scores": { "L_score": 82 },
      "dims": {
        "D1": { "score": 0.85, "label": "Pronunciation" },
        "D2": { "score": 0.78, "label": "Fluency" },
        ...
      },
      "vocab_scores": {...}, "phrase_scores": {...}, "mission_scores": {...},
      "weakest_sub_dim": "D2.pace",
      "summary": [...], "toptip": "..."
    }
  }
}
```

**v2** (HTTP **201**, không phải 200):
```json
{
  "data": {
    "lessonScore": {
      "lessonId": "lesson.008",
      "scores": { "VScore": 20, "PScore": 0, "MScore": 0, "LScore": 5 },
      "dims": {
        "D1": { "D1a": 0, "D1b": 0, "D1c": 0, "score": 0 },
        "D2": { "D2a": 100, "D2b": 100, "D2c": 100, "score": 100 },
        "D3": { "D3a": 100, "D3b": 90, "score": 95 },
        "D4": { "D4a": 90, "D4b": 100, "score": 95 },
        "D5": { "D5a": 0, "D5b": 25, "score": 12.5 },
        "D6": { "D6a": 100, "D6b": 100, "score": 100 }
      },
      "vocabScores": {...}, "phraseScores": {...}, "missionScores": {...},
      "weakestDim": "D5",
      "weakestSubDim": "D5a",
      "summary": [...], "toptip": "..."
    }
  }
}
```

### 9.2 Khác biệt chính

- Wrap key: `lesson_score` → **`lessonScore`**.
- `scores`: chỉ có `L_score` → giờ có **4 field** `VScore`, `PScore`, `MScore`, `LScore`.
- `dims.Dx`: bỏ `label`, thêm **sub-dimensions** (D1a/D1b/D1c, D2a/D2b/D2c, D3a/D3b, D4a/D4b, D5a/D5b, D6a/D6b) + `score`.
- Thêm `lessonId`, `weakestDim`.
- Snake_case keys (`vocab_scores`, `phrase_scores`, `mission_scores`, `weakest_sub_dim`) → camelCase.

### 9.3 Impact lên SDK

- `Score.swift` rewrite:
  - `LessonScoreScalars` → `LessonScoreSummary` với 4 field `vScore/pScore/mScore/lScore` (CodingKeys `VScore/PScore/MScore/LScore`).
  - `DimensionScore`: bỏ `label`, dùng `score: Double` + `subScores: [String: Double]` (dynamic — vì số sub-dim mỗi D khác nhau).
  - `LessonScore`: thêm `lessonId: String`, `weakestDim: String?`.
  - Wrap key `lesson_score` → `lessonScore` trong `ScoreLessonResponse`.

---

## 10. Endpoint bị bỏ

| Endpoint | SDK method hiện tại | Hành động |
|---|---|---|
| `POST /learning/session/overall` | `LearningService.scoreOverall()` | Xóa method + types `OverallProfile`, `OverallProfileResponse` |
| `POST /learning/session/:convId/timeout` | `LearningService.sessionTimeout(...)` | Xóa method + types `TimeoutType`, `TimeoutRequest`, `TimeoutResponse`. Timeout giờ tự handle qua SSE `stream_end.reason` |
| `GET /learning/progress` | `LearningService.progress()` | Rename thành `lessonStats()`, đổi path sang `/learning/lesson-stats` |
| `GET /learning/rolling-score` | `LearningService.rollingScore(...)` | Xóa method + type `RollingScore`. Dữ liệu tương đương lấy từ `/dashboard.qualityScore` + `/dashboard.overallScore` |

---

## 11. Endpoint mới

### 11.1 `GET /learning/dashboard?days=7&period=week|month`

Response data:
```json
{
  "status": "Active | Starter | Behind | Off pace",
  "qualityScore": [{ "date": "YYYY-MM-DD", "avgScore": number | null }],
  "learningTime": {
    "period": "week | month",
    "entries": [{ "label", "date" | "startDate"/"endDate", "durationMinutes" }],
    "totalMinutes": number,
    "avgMinutes": number | null
  },
  "overallScore": {
    "LScore": number,
    "dims": { "D1": ... "D6" },
    "weakestDim": "D1",
    "strongestDim": "D5",
    "trend": { "D1": "+0.00", ... },
    "lastOverallFeedback": "...",
    "lastUpdatedAt": "ISO",
    "batchCount": number,
    "totalLessons": number
  } | null
}
```

Notes:
- `status` `"Off pace"` có space → cần custom decoder hoặc raw value.
- `overallScore` có thể `null` (chưa đủ data).

### 11.2 `GET /learning/current-lesson`

Trả lesson đang/sắp học. Shape của `data.lesson` = shape item trong `/learning/lessons` (`Lesson` model SDK đã có).

`data.lesson` có thể `null` nếu user chưa onboarding.

### 11.3 `GET /learning/lesson-stats`

Shape giống `Progress` cũ → SDK chỉ cần rename type `Progress` → `LessonStats` và đổi path.

### 11.4 `GET /api/timestamp`

Đã có hook `TimestampConfig` trong SDK. Caller chỉ cần set `timestampConfig: .init(path: "api/timestamp")` khi tạo `ApeConfig`.

### 11.5 Impact lên SDK

- Tạo `Models/Learning/Dashboard.swift` (Dashboard, DashboardQualityScorePoint, DashboardLearningTime, DashboardLearningTimeEntry, DashboardOverallScore, LearningStatus, DashboardPeriod).
- Tạo `Models/Learning/CurrentLesson.swift` (wrap `{ lesson: Lesson? }`).
- Rename `Models/Learning/Progress.swift` → `LessonStats.swift` (chỉ giữ type `LessonStats`, xóa `RollingScore`, `OverallProfile`).
- `LearningService`: thêm `dashboard(...)`, `currentLesson()`, `lessonStats()`.

---

## 12. Error codes — bổ sung

### 12.1 Signature error codes (mới)

| errorCode | HTTP | Meaning |
|---|---|---|
| `ERR01` | 400 | Signature payload format invalid |
| `ERR02` | 400 | API key inside signature invalid |
| `ERR03` | 400 | Timestamp mismatch (header vs payload) |
| `ERR04` | 400 | Timestamp không phải số |
| `ERR05` | 400 | Signature expired (> 5 min) |
| `ERR06` | 400 | Không decrypt được signature |
| `ERR07` | 503 | API key verification service unreachable |
| `ERR08` | 400 | Required signature header missing |
| `ERR09` | 400 | Header signature empty |

### 12.2 Khác

| errorCode | HTTP | Meaning |
|---|---|---|
| `ERR105` | 408 | Quiz timer expired |

### 12.3 Impact lên SDK

- `ApeErrorCode` enum: thêm `ERR01...ERR09`, `ERR105`. Docstring kèm meaning.

---

## 13. Signature (Section 9)

SDK đã có hook `SignatureProvider` trong `ApeConfig` → caller tự implement RSA-PKCS1 theo example Swift trong v2 §9.6.

Không cần code mới trong SDK; chỉ cần update docstring `ApeConfig.signatureProvider` để chỉ rõ scheme `{timestamp}@@@{apiKey}` hoặc `{timestamp}@@@{apiKey}@@@{nonce}`.

---

## 14. Checklist file SDK cần sửa

| File | Hành động |
|---|---|
| `Models/Learning/Onboarding.swift` | + `A0`; `l1Language` required; thêm `targetLanguage` required |
| `Models/Learning/OnboardingResponse.swift` | **MỚI** |
| `Models/Learning/Lesson.swift` | `Mission.introAudioUrl` |
| `Models/Learning/LessonDetail.swift` | `Vocabulary.audioUrl`; `LessonDetail.introAudioUrl`; `Question.prompt` nullable; `SentenceBuild.wordGiven` |
| `Models/Learning/Session.swift` | LessonTurn* CodingKeys camelCase; `CreateConversationResponse` mở rộng |
| `Models/Learning/Quiz.swift` | QuizEval* camelCase + 3 field mới; **xóa Timeout*** |
| `Models/Learning/Score.swift` | Rewrite (sub-dims, V/P/M/L, weakestDim, lessonId); **xóa OverallProfile** |
| `Models/Learning/Progress.swift` | Đổi tên type → `LessonStats`; xóa `RollingScore`, `OverallProfile` |
| `Models/Learning/Dashboard.swift` | **MỚI** |
| `Models/Learning/CurrentLesson.swift` | **MỚI** |
| `Streaming/LearningSSEParser.swift` | `stream_end.reason` + camelCase CodingKeys |
| `Streaming/LearningStreamEvent.swift` | `streamEnd` thêm `reason`; doc audioUrl full URL |
| `Core/LearningService.swift` | Xóa: `scoreOverall/sessionTimeout/rollingScore`; rename: `progress → lessonStats`; thêm: `dashboard/currentLesson/quizList/quizDetail`; `listLessons(page:, limit:)`; onboarding return type |
| `Core/ApeError.swift` | + ERR01–ERR09, ERR105 |
| `Core/ApeClient.swift` | Docstring example flow update |
| `Tests/*` | Audit fixture snake → camel; xóa test legacy; thêm test endpoint mới |
