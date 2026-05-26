# API Changes — AperoServiceKitSwift vs Server `iip505.dev`

> Nguồn so sánh
> - **Server (mới nhất):** `https://api-chatbot-ai-iip505.dev.aperogroup.ai/docs-json` — tổng cộng **42 endpoint**, prefix `/api/v1/` (trừ `/api/timestamp`, `/health`).
> - **SDK hiện tại:** `Sources/AperoServiceKitSwift/Core/{AuthService,LearningService,UploadService}.swift` — tổng cộng **17 lần gọi**.
> - Ngày chụp: 2026-05-21.

---

## 1. Tổng quan

| Hạng mục | Số lượng |
|---|---:|
| Endpoint server hiện có | 42 |
| Endpoint SDK đang gọi | 17 |
| ✅ Khớp (path + method) | 13 |
| ⚠️ Cần cập nhật (đổi query / body / path / deprecated) | 4 |
| ❌ Server đã bỏ — SDK vẫn gọi | 2 |
| ➕ Server thêm mới — SDK chưa hỗ trợ | 25 |

---

## 2. Lỗi chính cần ưu tiên (BREAKING)

### 2.1. `GET learning/progress` — **server đã bỏ**
SDK: `LearningService.progress()` (`LearningService.swift:193-196`).
Thay thế: gộp vào `GET /api/v1/learning/dashboard?days=&period=` + `GET /api/v1/learning/lesson-stats`.

### 2.2. `GET learning/rolling-score?startDate&endDate` — **server đã bỏ**
SDK: `LearningService.rollingScore(startDate:endDate:)` (`LearningService.swift:200-214`).
Thay thế: `GET /api/v1/learning/dashboard?days=<N>&period=week|month`.

### 2.3. `GET upload/presigned-url` — **đổi query params**
SDK: `UploadService.presignedURL(fileName:contentType:size:)` (`UploadService.swift:17-31`).
| Param | SDK | Server | Ghi chú |
|---|---|---|---|
| `fileName` | ✅ | ✅ | Khớp |
| `contentType` | ✅ | ✅ | Khớp |
| `size` | ✅ gửi | ❌ không còn | **Bỏ** |
| `expiresIn` | ❌ | ✅ | **Thêm** (optional) |
| `contentMD5` | ❌ | ✅ | **Thêm** (optional, hữu ích để integrity check) |

### 2.4. `POST learning/session/overall` — **deprecated**
SDK: `LearningService.scoreOverall()` (`LearningService.swift:169-175`).
Summary trên server ghi rõ "deprecated, use GET /dashboard". Vẫn còn nhưng nên migrate.

---

## 3. So khớp chi tiết — `auth/*`

| SDK call | Server | Status | Note |
|---|---|---|---|
| `POST auth/login` (`AuthService.swift:22`) | `POST /api/v1/auth/login` | ✅ | Body `AuthLoginDto { deviceId }` khớp `LoginRequest`. |
| `POST auth/refresh` (`AuthService.swift:42`) | `POST /api/v1/auth/refresh` | ✅ | Server khai báo `body: application/json: object` (rỗng / placeholder), SDK gửi `nil` + header `Authorization: Bearer <refreshToken>` — vẫn ok. |
| `GET auth/me` (`AuthService.swift:60`) | `GET /api/v1/auth/me` | ✅ | — |
| `POST auth/logout` (`AuthService.swift:66`) | `POST /api/v1/auth/logout` | ✅ | — |

---

## 4. So khớp chi tiết — `learning/*` + `conversations`

| SDK call | Server | Status | Note |
|---|---|---|---|
| `POST learning/session/:convId` (SSE) (`LearningService.swift:38`) | `POST /api/v1/learning/session/{conversationId}` | ✅ | Body `SessionTurnDto { message?, audioUrl? }` khớp `SessionTurnRequest`. |
| `POST learning/onboarding` (`LearningService.swift:106`) | `POST /api/v1/learning/onboarding` | ✅ | Server schema `object` (free-form). |
| `GET learning/lessons` (`LearningService.swift:112`) | `GET /api/v1/learning/lessons?page&limit` | ⚠️ | SDK **không gửi `page,limit`** — sẽ dùng default server. Cân nhắc expose pagination. |
| `GET learning/lessons/:id` (`LearningService.swift:119`) | `GET /api/v1/learning/lessons/{id}` | ✅ | — |
| `GET learning/lessons/:id/scores` (`LearningService.swift:125`) | `GET /api/v1/learning/lessons/{id}/scores` | ✅ | — |
| `POST conversations` (`LearningService.swift:134`) | `POST /api/v1/conversations` | ⚠️ | Body server mở rộng: `CreateConversationDto { lessonId?, title?, model?, instructions?, temperature?, topP?, maxTokens? }` — **`lessonId` giờ là optional** trên server. SDK đang ép required. Có thể giữ nguyên nếu use case chỉ cần lesson. |
| `POST learning/session/:convId/quiz-eval` (`LearningService.swift:149`) | `POST /api/v1/learning/session/{conversationId}/quiz-eval` | ✅ | Body `QuizEvalDto { quizId, userAnswer }`. |
| `POST learning/session/:convId/score` (`LearningService.swift:158`) | `POST /api/v1/learning/session/{conversationId}/score` | ✅ | — |
| `POST learning/session/overall` (`LearningService.swift:170`) | `POST /api/v1/learning/session/overall` | ⚠️ | **Deprecated** — server gợi ý `GET /dashboard`. |
| `POST learning/session/:convId/timeout` (`LearningService.swift:183`) | `POST /api/v1/learning/session/{conversationId}/timeout` | ✅ | Body `SessionTimeoutDto { type }`. |
| `GET learning/progress` (`LearningService.swift:194`) | — | ❌ | **Đã bỏ.** Dùng `dashboard` + `lesson-stats`. |
| `GET learning/rolling-score` (`LearningService.swift:205`) | — | ❌ | **Đã bỏ.** Dùng `dashboard?days=...`. |

---

## 5. So khớp chi tiết — `upload/*`

| SDK call | Server | Status | Note |
|---|---|---|---|
| `GET upload/presigned-url?fileName&contentType&size` (`UploadService.swift:29`) | `GET /api/v1/upload/presigned-url?fileName&contentType&expiresIn&contentMD5` | ⚠️ | Bỏ `size`, thêm `expiresIn` + `contentMD5`. Xem 2.3. |

---

## 6. Endpoint server thêm mới — SDK **chưa hỗ trợ**

### 6.1. Tag `Application`
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/api/timestamp` | Get current timestamp. SDK đã consume gián tiếp qua `TimestampConfig`, nhưng chưa expose như public API. |

### 6.2. Tag `Heath` *(sic — typo trên server)*
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/health` | Health check. |

### 6.3. Tag `learning` — endpoint mới
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/api/v1/learning/current-lesson` | Lesson đang học (AVAILABLE) hoặc lesson COMPLETED gần nhất. |
| `GET` | `/api/v1/learning/dashboard?days&period` | **Thay** `progress` + `rolling-score`. Trả status, quality score, learning time, overall score. |
| `GET` | `/api/v1/learning/lesson-stats` | Aggregate: total, completed, percent, current level. |
| `POST` | `/api/v1/learning/lessons/assemble` | Assemble lesson từ IDs (LLM gọi trong session). Body `AssembleLessonDto { lessonId, vocabIds?, phraseIds?, questionIds? }`. |
| `POST` | `/api/v1/learning/lessons/{id}/gen-next` | `[TEST]` trigger gen-next lesson — có thể bỏ qua. |
| `GET` | `/api/v1/learning/session/{convId}/quizzes` | List quiz của 1 conversation. Gọi sau khi nhận `stream_end isFinished: true`. |
| `GET` | `/api/v1/learning/session/{convId}/quizzes/{quizId}` | Chi tiết 1 quiz theo ref `quiz.001`. |
| `GET` | `/api/v1/learning/session/{convId}/quiz-answers` | Toàn bộ quiz answers + scores của conversation. |

### 6.4. Tag `conversations` — CRUD đầy đủ (SDK mới có `POST`)
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/api/v1/conversations?skip&take&search` | List conversations. |
| `GET` | `/api/v1/conversations/{id}` | Get by ID. |
| `PATCH` | `/api/v1/conversations/{id}` | Update metadata. |
| `DELETE` | `/api/v1/conversations/{id}` | Delete conversation. |

### 6.5. Tag `messages` — **toàn bộ là mới**
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/api/v1/conversations/{convId}/messages?page&limit` | Lịch sử message. |
| `POST` | `/api/v1/conversations/{convId}/messages/completions` | Chat completion **non-stream**. Body `ChatCompletionsRequestDto { content, model? }`, resp `ChatCompletionsResponseDto { message }`. |
| `POST` | `/api/v1/conversations/{convId}/messages/stream` | Chat **SSE** (khác `learning/session` ở chỗ là general chat). Body `CreateMessageDto { content, model?, voiceId? }`. |
| `POST` | `/api/v1/conversations/{convId}/messages/stop` | Stop ongoing stream. Body `StopMessageDto { threadId, runId }`. |
| `DELETE` | `/api/v1/conversations/{convId}/messages/{messageId}` | Xóa message. |

### 6.6. Tag `assistants` — **toàn bộ là mới**
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/api/v1/assistants?skip&take&search` | List assistants. |
| `POST` | `/api/v1/assistants` | Create. Body `CreateAssistantDto { providerAssistantId?, name, description?, instructions, temperature?, topP?, maxTokens? }`. |
| `GET` | `/api/v1/assistants/{id}` | Get. |
| `PATCH` | `/api/v1/assistants/{id}` | Update. Body `UpdateAssistantDto`. |
| `DELETE` | `/api/v1/assistants/{id}` | Delete. |

### 6.7. Tag `Voices` — **toàn bộ là mới**
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/api/v1/voices` | List user voices + default voices. |
| `POST` | `/api/v1/voices` | Upload voice (S3 key đã có sẵn). Body `CreateVoiceDto { name, voicePath }`. |
| `DELETE` | `/api/v1/voices/{id}` | Soft delete. |

---

## 7. Khuyến nghị migration

### 7.1. Bắt buộc (BREAKING — sẽ fail trên môi trường mới)
1. **Bỏ** `LearningService.progress()` và `LearningService.rollingScore(...)`. Thay bằng `dashboard(days:period:)` + `lessonStats()`.
2. **Sửa** `UploadService.presignedURL(...)` — bỏ `size`, thêm `expiresIn`, `contentMD5`.
3. **Bỏ** `Models/Learning/Progress.swift` (Progress, RollingScore) → thay bằng `Dashboard`, `LessonStats` DTO mới.

### 7.2. Nên làm
4. Mark `LearningService.scoreOverall()` là `@available(*, deprecated, message: "Use dashboard()")`.
5. Mở rộng `createConversation` để nhận thêm `title`, `model`, `instructions`, `temperature`, `topP`, `maxTokens` (optional).
6. Thêm pagination params `page`, `limit` vào `listLessons()`.

### 7.3. Mở rộng (theo nhu cầu sản phẩm)
7. Bổ sung service `MessagesService` cho `messages/{completions,stream,stop}` + history + delete — đây là **luồng chat mới** song song với `learning/session`.
8. Bổ sung CRUD `conversations/{id}` (GET, PATCH, DELETE, LIST) trong `LearningService` hoặc tách `ConversationsService`.
9. Bổ sung service `AssistantsService` + DTOs.
10. Bổ sung service `VoicesService` + DTOs. Lưu ý `voicePath` cần upload qua `/upload/presigned-url` trước rồi POST `key` về.
11. Bổ sung `GET /learning/current-lesson`, `GET /learning/session/{convId}/quizzes*` — phục vụ flow quiz sau `stream_end`.
12. Cân nhắc expose `POST /learning/lessons/assemble` nếu client cần gọi (mặc định là LLM gọi).

---

## 8. Phụ lục — Bảng đối chiếu nhanh tất cả 42 endpoint server

| Tag | Method | Path | SDK |
|---|---|---|---|
| Application | GET | `/api/timestamp` | gián tiếp qua `TimestampConfig` |
| Heath | GET | `/health` | — |
| Auth | POST | `/api/v1/auth/login` | ✅ |
| Auth | POST | `/api/v1/auth/logout` | ✅ |
| Auth | GET | `/api/v1/auth/me` | ✅ |
| Auth | POST | `/api/v1/auth/refresh` | ✅ |
| Upload | GET | `/api/v1/upload/presigned-url` | ⚠️ đổi query |
| Voices | GET | `/api/v1/voices` | — |
| Voices | POST | `/api/v1/voices` | — |
| Voices | DELETE | `/api/v1/voices/{id}` | — |
| assistants | GET | `/api/v1/assistants` | — |
| assistants | POST | `/api/v1/assistants` | — |
| assistants | GET | `/api/v1/assistants/{id}` | — |
| assistants | PATCH | `/api/v1/assistants/{id}` | — |
| assistants | DELETE | `/api/v1/assistants/{id}` | — |
| conversations | GET | `/api/v1/conversations` | — |
| conversations | POST | `/api/v1/conversations` | ⚠️ body mở rộng |
| conversations | GET | `/api/v1/conversations/{id}` | — |
| conversations | PATCH | `/api/v1/conversations/{id}` | — |
| conversations | DELETE | `/api/v1/conversations/{id}` | — |
| learning | GET | `/api/v1/learning/current-lesson` | — |
| learning | GET | `/api/v1/learning/dashboard` | — (thay `progress`+`rolling-score`) |
| learning | GET | `/api/v1/learning/lesson-stats` | — |
| learning | GET | `/api/v1/learning/lessons` | ✅ (chưa truyền pagination) |
| learning | POST | `/api/v1/learning/lessons/assemble` | — |
| learning | GET | `/api/v1/learning/lessons/{id}` | ✅ |
| learning | POST | `/api/v1/learning/lessons/{id}/gen-next` | — (test) |
| learning | GET | `/api/v1/learning/lessons/{id}/scores` | ✅ |
| learning | POST | `/api/v1/learning/onboarding` | ✅ |
| learning | POST | `/api/v1/learning/session/overall` | ⚠️ deprecated |
| learning | POST | `/api/v1/learning/session/{convId}` | ✅ (SSE) |
| learning | GET | `/api/v1/learning/session/{convId}/quiz-answers` | — |
| learning | POST | `/api/v1/learning/session/{convId}/quiz-eval` | ✅ |
| learning | GET | `/api/v1/learning/session/{convId}/quizzes` | — |
| learning | GET | `/api/v1/learning/session/{convId}/quizzes/{quizId}` | — |
| learning | POST | `/api/v1/learning/session/{convId}/score` | ✅ |
| learning | POST | `/api/v1/learning/session/{convId}/timeout` | ✅ |
| messages | GET | `/api/v1/conversations/{convId}/messages` | — |
| messages | POST | `/api/v1/conversations/{convId}/messages/completions` | — |
| messages | POST | `/api/v1/conversations/{convId}/messages/stop` | — |
| messages | POST | `/api/v1/conversations/{convId}/messages/stream` | — |
| messages | DELETE | `/api/v1/conversations/{convId}/messages/{messageId}` | — |
