# Mobile API Integration Guide

> Base URL DEV: `https://api-chatbot-ai-iip505.dev.aperogroup.ai/`  
> Base URL PROD: `https://api-chatbot-ai-iip505.aperogroup.ai/` — credentials xem [§14](#14-production-environment)  
> All requests and responses are `application/json` unless noted otherwise.

---

## Changelog

| Date | Section | Change |
|------|---------|--------|
| 2026-06-08 | [§5.4 Session (SSE)](#54-session-sse-streaming), [§7 SSE Event Reference](#7-sse-event-reference) | **`lesson_turn` bổ sung mission-moment data từ AI Core**: event `lesson_turn` giờ trả thêm `flags.missionMomentTitle` (string tiêu đề mission moment, `null` khi không phải mission moment) và `flags.justCompleted` đổi từ `boolean` → **mảng mission IDs vừa hoàn thành turn này** (e.g. `["mission.001"]`, rỗng `[]` nếu không có). Đồng thời cập nhật doc cho đúng shape thực tế: `npcLines` là **mảng object** (`{emotion, action, pace, emphasis[]}`) chứ không phải string, `displayMissions` là **mảng string** (set ở turn đầu) chứ không phải boolean. BE passthrough nguyên payload AI Core — FE đọc thẳng các field mới này. |
| 2026-06-06 | [§15 Current Subscription](#15-current-subscription--get-apiv1subscriptionscurrent) | **Apple sub chuyển sang trust Midas 100% — ⚠️ BREAKING khối `apple`**: khối `apple` của `GET /subscriptions/current` (và guard 409 thiết-bị-đã-có-sub ở [§13.4](#134-step-3--vào-app-đăng-nhập--nhận-diện)) giờ **passthrough nguyên response Midas** (`externalUserId = deviceId`) — **CÙNG SHAPE với khối `stripe`** (`customer/allSubscriptions/byProvider/currentSubscriptions/hasMultipleActiveWarning`). Shape cũ `{hasActiveSub, isFrozen, subscription}` **bị bỏ**; FE check active = `apple.currentSubscriptions.length > 0`. Điều kiện: mobile **phải gắn `appAccountToken = deviceId`** lúc mua IAP; sau mua, sub hiện khi webhook Apple→Midas ngấm (vài giây). `POST /subscriptions/apple/register` → **DEPRECATED** (không còn cần để /current thấy sub). Side-fix bên Midas: bỏ filter `autoRenew: true` — user **tắt auto-renew nhưng gói còn hạn** giờ vẫn được tính là có sub (trước đây bị báo nhầm là hết, ảnh hưởng cả khối `stripe`). |
| 2026-06-06 | [§5.5 Quiz List](#55-quiz-list-for-conversation) | **Fix quiz list phình quá 5 câu**: `GET /session/:convId/quizzes` (và `questions[]` trong lesson detail) có thể trả 6-7 câu khi user học lại lesson (vd sau khi regen learning path) — set quiz mới của AI Core bị **cộng dồn** vào set cũ thay vì thay thế. Giờ set quiz của lần talk hoàn tất gần nhất **thay thế** set cũ → list luôn ≤ 5 câu, khớp `selectedQuizIds`. Câu đã trả lời ở conversation cũ không bị ảnh hưởng. |
| 2026-06-06 | [§13.4 Stripe Register](#134-step-3--vào-app-đăng-nhập--nhận-diện) | **Fix: chặn device đổi email khi gói còn active**: device đã định danh với một email mà gói Stripe của nó **còn active** giờ gọi `stripe/register` với **email khác** sẽ bị `409 ERR111` (`"Device already identified with another email that has an active subscription"`) — trước đây đổi được tự do, làm email cũ bị nhả ra dù gói vẫn gắn với device. Chỉ đổi email được khi gói của email cũ **hết hạn**; gọi lại với chính email đang giữ vẫn ok (idempotent). |
| 2026-06-06 | [§13.4 Stripe Register](#134-step-3--vào-app-đăng-nhập--nhận-diện) | **Định danh 1-device nới theo trạng thái gói**: `409 ERR111` (`"Email already identified on another device"`) giờ chỉ trả khi device đang giữ email **còn gói Stripe active**. Gói **hết hạn** → device mới định danh được, email **chuyển sang device mới** (device cũ mất email) — đồng bộ với luồng mua lại ở [§13.2](#132-step-1--funnelfox-onboarding-no-auth): hết hạn → re-onboard funnel → mua gói mới → định danh tài khoản mới. |
| 2026-06-06 | [§13.2 FunnelFox Onboarding](#132-step-1--funnelfox-onboarding-no-auth) | **Fix 500 khi gọi lại funnelfox sau khi email đã định danh trên device**: trước đây gọi `POST /onboarding/funnelfox` với email đã qua `stripe/register` bị `500 ERR19` (unique constraint trên `email`). Giờ guard active-sub check cả device account giữ email: gói **đang active** → `409 ERR111`; gói **hết hạn / chưa mua** → re-onboard bình thường (phục vụ luồng mua lại trên funnel), email vẫn thuộc device account (không bị giật lại). |
| 2026-06-06 | [§5.1b FunnelFox Onboarding](#51b-funnelfox-onboarding-no-auth), [§13.2](#132-step-1--funnelfox-onboarding-no-auth) | **Miễn API Signature cho `POST /api/v1/learning/onboarding/funnelfox`**: endpoint này được loại khỏi danh sách route bị check signature ([§9](#9-api-signature)) — caller (web funnel/FunnelFox) **không cần** gửi `x-api-signature`/`x-api-timestamp`. Các API `/api/v1/learning/*` khác vẫn yêu cầu signature như cũ. |
| 2026-06-06 | [§16 Text-to-Speech](#16-text-to-speech--post-apiv1tts) | **New endpoint `POST /api/v1/tts`**: chuyển văn bản  thành giọng nói, trả `{audioUrl}` (URL HTTPS đầy đủ). Voice luôn là giọng mặc định hệ thống — không nhận tham số voice. Xử lý đồng bộ, có thể tới 60s — client đặt timeout ≥ 65s. Dành cho nhu cầu đọc văn bản ngoài luồng session (audio trong lesson vẫn tự sinh qua SSE `tts_ready` như cũ). |
| 2026-06-06 | [§5.4 Session (SSE)](#54-session-sse-streaming) | **Fix replay mất `selectedQuizIds`**: call lại `POST /session/:convId` sau khi conversation đã kết thúc (timeout hoặc completed) trước đây trả `selectedQuizIds: []` — giờ replay **đọc lại danh sách quiz đã lưu bền** và trả đúng list như event kết thúc đầu tiên (khớp `GET /session/:convId/quizzes`). `[]` chỉ khi lesson thực sự không có quiz. |
| 2026-06-06 | [§15 Current Subscription](#15-current-subscription--get-apiv1subscriptionscurrent) | **New section**: tài liệu hóa `GET /api/v1/subscriptions/current` với response thực tế — 2 khối `apple` (gắn theo thiết bị) + `stripe` (mirror từ Midas, gắn theo tài khoản sau khi định danh email). Example đầy đủ cho cả 2 case: **có gói Stripe active** và **không có gì**. FE check "đang có gói" = `apple.hasActiveSub` hoặc `stripe.currentSubscriptions.length > 0`; giá Stripe tính bằng cent; ưu tiên `computedStatus`/`isCurrentlyActive` thay vì `status`. Swagger cũng được bổ sung tương ứng. |
| 2026-06-06 | [§5.4b Talk Timer Start/End](#54b-talk-timer-start--end-pauseresume) | **New: pause/resume talk timer (cặp API PHỤ)** — `POST /session/:convId/talk/end` (pause) + `POST /session/:convId/talk/start` (resume). **Timer bắt đầu thực sự vẫn theo luồng cũ** (user gửi message đầu tiên qua POST /session/:convId) — cặp API này chỉ phục vụ **dừng giữa chừng**: end chốt sổ số giây đã talk, start resume phần còn lại (vd timeTalk 300s, talk 200s rồi pause → resume đếm tiếp 100s); `talk/start` khi `notStarted` là no-op. Cả 2 idempotent theo trạng thái, trả `{status, timeTalkSec, elapsedSec, remainingSec}` với `status: notStarted\|running\|pending\|expired\|finished` (`finished` = học xong trọn vẹn — terminal, không xuất hiện ở 2 API talk vì conversation finished trả 400). Gửi message khi `pending` cũng tự resume. **FE phải gọi `talk/end` mỗi khi user rời màn hình talk** — không gọi thì thời gian treo app vẫn bị tính. Phân biệt kết thúc completed vs timeout vẫn dùng `reason` trong SSE / `endReason` — không dựa vào `talkStatus`. |
| 2026-06-05 | [§13.4 Stripe Register](#134-step-3--vào-app-đăng-nhập--nhận-diện) | **Merge onboarding TẮT + định danh 1-device**: `POST /api/v1/subscriptions/stripe/register` hiện chỉ **định danh email** (Midas gắn gói đã mua vào tài khoản + set email cho tài khoản trên máy) và check thiết bị đã có sub — **không** còn đồng bộ onboarding/learning-path từ funnel về máy. **Mỗi email chỉ định danh được 1 device**: device đầu tiên giữ email, device thứ hai gọi cùng email → `409 ERR111` (`"Email already identified on another device"`); gọi lại từ chính device đã định danh vẫn ok. Response **bỏ field `synced`** (`data` chỉ còn `user`). Guard 409 thiết-bị-đã-có-sub giữ nguyên. |
| 2026-06-05 | [§14 Production Environment](#14-production-environment) | **New**: công bố Base URL PROD `https://api-chatbot-ai-iip505.aperogroup.ai/` + credentials production (`apiKey`, `publicKey`) dùng cho API Signature ([§9](#9-api-signature)). |
| 2026-06-05 | [§5.3 Lesson Detail](#53-lesson-detail), [§11 Explore Flow](#11-explore-flow) | **Explore content fallback**: with `?source=explore`, a lesson outside the user's LP no longer returns empty `missions`/`vocabulary`/`phrases` — BE falls back to the lesson's seeded base content (master assignments). `questions` is excluded from the fallback (stays `[]` until session end, same as LP); lesson-level `intro`/`introAudioUrl` are always `null` in Explore; fallback missions have `introAudioUrl: null`. |
| 2026-06-05 | [§5.12 Dashboard](#512-dashboard) | **`learningTime` formula fixed**: `durationMinutes` is now *activity-anchored* — counts from the user's **first message** (bot greeting / idle time before actually talking is excluded) over all session activity events (messages + quiz opens + quiz answers + scoring), with each idle gap capped at 5 minutes. A lesson left open overnight no longer inflates learning time (e.g. 496m → 2m). No response shape change — only the values are now accurate. |
| 2026-06-05 | [§5.3 Lesson Detail](#53-lesson-detail) | **New field `scenario.descriptionAudioUrl`**: TTS audio for `scenario.description`. Generated synchronously on the first lesson-detail call, cached on the Scenario row (shared content — same URL for every user). `null` until generated or when `description` is null — handle like other audio fields. |
| 2026-06-03 | [§5.3 Lesson Detail](#53-lesson-detail), [§5.7 Quiz Evaluation](#57-quiz-evaluation) | **New flag `pendingScore`**: when the last quiz-eval returns `allQuizCompleted: true`, BE marks the conversation as *learned* (talk + quiz done). Lesson Detail now returns `pendingScore: true` + `pendingScoreConversationId` until `POST /session/:convId/score` is called — use it to detect lessons finished but not yet scored (e.g. after app restart). |
| 2026-06-02 | [§13 Onboarding qua Funnel + FunnelFox/Stripe](#13-onboarding-qua-funnel--funnelfoxstripe-no-auth--sync) | **New**: no-auth `POST /api/v1/learning/onboarding/funnelfox` (body adds required `email`) lets a user onboard on the funnel before installing the app. On app launch, `POST /api/v1/subscriptions/stripe/register` claims the purchased subscription by email and syncs the funnel onboarding data to the device account (response gains a `synced` flag). Rejected with `409 ERR111` when the email already owns an active subscription. Summary also in [§5.1b](#51b-funnelfox-onboarding-no-auth). |
| 2026-05-27 | [§5.1 Onboarding](#51-onboarding) | **Validation hardened**: `l1_language` now strict enum (`vi` `ja` `ko` `th` `pt` `es` `fr` `de` `hi`) — sending `"en"` returns `400 ERR16`. `current_cefr` / `target_cefr` validated against `A0`–`C2`. Failure cases table updated. |
| 2026-05-27 | [§5.3 Lesson Detail](#53-lesson-detail) | Added `?source=explore` query param to bypass LP lock check for Explore mode. |
| 2026-05-27 | [§11 Explore Flow](#11-explore-flow) | Added step `2.5 GET /lessons/:id?source=explore` to flow overview. |

---

## Table of Contents

- [Mobile API Integration Guide](#mobile-api-integration-guide)
  - [Table of Contents](#table-of-contents)
  - [1. Global Request Headers](#1-global-request-headers)
  - [2. Global Response Format](#2-global-response-format)
    - [Success (all non-SSE endpoints)](#success-all-non-sse-endpoints)
    - [Error](#error)
  - [3. Error Codes Reference](#3-error-codes-reference)
  - [4. Authentication](#4-authentication)
    - [4.1 Login](#41-login)
    - [4.2 Refresh Token](#42-refresh-token)
    - [4.3 Get Current User](#43-get-current-user)
    - [4.4 Logout](#44-logout)
    - [Token Refresh Strategy](#token-refresh-strategy)
  - [5. Learning Flow](#5-learning-flow)
    - [Complete Flow Overview](#complete-flow-overview)
    - [5.1 Onboarding](#51-onboarding)
    - [5.1b FunnelFox Onboarding (no auth)](#51b-funnelfox-onboarding-no-auth)
    - [5.2 List Lessons](#52-list-lessons)
    - [5.3 Lesson Detail](#53-lesson-detail)
    - [5.4 Session (SSE Streaming)](#54-session-sse-streaming)
      - [Create Conversation](#create-conversation)
    - [5.4b Talk Timer Start / End (pause/resume)](#54b-talk-timer-start--end-pauseresume)
      - [Start / Resume Talk Timer](#start--resume-talk-timer)
      - [End / Pause Talk Timer](#end--pause-talk-timer)
      - [Lưu ý tích hợp](#lưu-ý-tích-hợp)
    - [5.5 Quiz List (for conversation)](#55-quiz-list-for-conversation)
    - [5.6 Quiz Detail](#56-quiz-detail)
    - [5.7 Quiz Evaluation](#57-quiz-evaluation)
    - [5.8 Score Lesson](#58-score-lesson)
    - [5.10 Lesson Stats](#510-lesson-stats)
    - [5.11 Current Lesson](#511-current-lesson)
    - [5.12 Dashboard](#512-dashboard)
    - [5.13 Lesson Score History](#513-lesson-score-history)
    - [5.14 List Messages](#514-list-messages)
  - [6. Upload (Presigned URL)](#6-upload-presigned-url)
  - [7. SSE Event Reference](#7-sse-event-reference)
    - [Full field matrix](#full-field-matrix)
  - [8. Enum Reference](#8-enum-reference)
    - [`LessonStatus`](#lessonstatus)
    - [`QuizType`](#quiztype)
    - [`LearningStatus`](#learningstatus)
  - [9. API Signature](#9-api-signature)
    - [9.1 Overview](#91-overview)
    - [9.2 How It Works](#92-how-it-works)
    - [9.3 Step-by-Step: Generating a Signature](#93-step-by-step-generating-a-signature)
    - [9.4 Timestamp Rules](#94-timestamp-rules)
    - [9.5 Server Timestamp Endpoint (Clock Sync)](#95-server-timestamp-endpoint-clock-sync)
    - [9.6 Implementation Examples](#96-implementation-examples)
    - [9.7 Signature Error Codes](#97-signature-error-codes)
  - [11. Explore Flow](#11-explore-flow)
    - [Complete Flow Overview](#complete-flow-overview-1)
    - [11.1 List Contexts](#111-list-contexts)
    - [11.2 List Topics & Scenarios](#112-list-topics--scenarios)
    - [11.3 Start Explore Session](#113-start-explore-session)
    - [11.4 Reset Scenario Progress](#114-reset-scenario-progress)
  - [12. Update User Profile](#12-update-user-profile)
    - [12.1 PATCH /api/v1/auth/me](#121-patch-apiv1authme)
    - [12.2 Supported Fields](#122-supported-fields)
    - [12.3 Supported Native Locales](#123-supported-native-locales)
    - [12.4 Failure Cases](#124-failure-cases)
  - [13. Onboarding qua Funnel + FunnelFox/Stripe (No-Auth → Sync)](#13-onboarding-qua-funnel--funnelfoxstripe-no-auth--sync)
    - [13.1 Tổng quan luồng](#131-tổng-quan-luồng)
    - [13.2 Step 1 — FunnelFox Onboarding (no auth)](#132-step-1--funnelfox-onboarding-no-auth)
    - [13.3 Step 2 — Thanh toán trên funnel](#133-step-2--thanh-toán-trên-funnel)
    - [13.4 Step 3 — Vào app: đăng nhập + nhận diện](#134-step-3--vào-app-đăng-nhập--nhận-diện)
    - [13.5 Lưu ý cho client](#135-lưu-ý-cho-client)
  - [14. Production Environment](#14-production-environment)
  - [15. Current Subscription — `GET /api/v1/subscriptions/current`](#15-current-subscription--get-apiv1subscriptionscurrent)
  - [16. Text-to-Speech — `POST /api/v1/tts`](#16-text-to-speech--post-apiv1tts)

---

## 1. Global Request Headers

| Header            | Required         | Value                  | Notes                      |
| ----------------- | ---------------- | ---------------------- | -------------------------- |
| `Content-Type`    | Yes (POST/PATCH) | `application/json`     |                            |
| `Authorization`   | Protected routes | `Bearer <accessToken>` | JWT access token           |
| `Accept`          | SSE endpoints    | `text/event-stream`    | Streaming session endpoint |
| `x-api-bundleid`  | Yes\*            | `com.yourapp.bundle`   | App bundle ID              |
| `x-api-timestamp` | Yes\*            | `1716000000000`        | Unix timestamp in ms       |
| `x-api-signature` | Yes\*            | `<signature>`          | Request signature          |
| `App-name`        | No               | `YourAppName`          | Application name           |

> **\*Signature headers**: currently optional — missing headers log a warning but do not block requests. Will be enforced (returns `401 ERR08`) once `SIGNATURE_REQUIRED=true` is set on the server. Include all 5 headers in every request to be forward-compatible.

---

## 2. Global Response Format

### Success (all non-SSE endpoints)

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {},
  "timestamp": "18/05/2026 10:30:00",
  "path": "/api/v1/learning/lessons",
  "traceId": "uuid-correlation-id"
}
```

> Always read from `data`. Ignore top-level wrapper fields for business logic.

### Error

```json
{
  "statusCode": 401,
  "message": "Unauthorized",
  "errorCode": "ERR15",
  "timestamp": "2026-05-18T10:30:00.000Z",
  "path": "/api/v1/learning/lessons",
  "correlationId": "uuid"
}
```

> Log `correlationId` to help backend debug issues.

---

## 3. Error Codes Reference

| errorCode | HTTP | Meaning                                         | Recommended Mobile Action                                                 |
| --------- | ---- | ----------------------------------------------- | ------------------------------------------------------------------------- |
| `ERR01`   | 400  | Signature payload format invalid                | Re-generate signature — check `@@@` separator                             |
| `ERR02`   | 400  | API key inside signature is invalid             | Verify the apiKey used to build the payload                               |
| `ERR03`   | 400  | Timestamp in signature ≠ `x-api-timestamp`      | Ensure both values come from the same `Date.now()` call                   |
| `ERR04`   | 400  | Timestamp is not a valid number                 | Send Unix ms (integer), not ISO string                                    |
| `ERR05`   | 400  | Signature expired (> 5 min old)                 | Use `Date.now()` at request time — do not cache                           |
| `ERR06`   | 400  | Signature could not be decrypted                | Verify you are using the correct RSA public key                           |
| `ERR07`   | 503  | API key verification service unreachable        | Retry with exponential backoff                                            |
| `ERR08`   | 400  | Required signature header missing               | Include all three: `x-api-signature`, `x-api-timestamp`, `x-api-bundleid` |
| `ERR09`   | 400  | Missing `timestamp` or `signature` param        | Both headers must be non-empty                                            |
| `ERR15`   | 401  | Unauthorized — missing or malformed token       | Clear tokens, redirect to login                                           |
| `ERR108`  | 401  | Access token expired                            | Call `POST /api/v1/auth/refresh`, retry once                                     |
| `ERR109`  | 401  | Token invalid (signature bad, version mismatch) | Clear tokens, redirect to login                                           |
| `ERR16`   | 400  | Validation failure — bad input fields           | Show field-level error to user                                            |
| `ERR100`  | 400  | Bad request (generic)                           | Check request body                                                        |
| `ERR24`   | 404  | Resource not found                              | Show "not found" screen                                                   |
| `ERR111`  | 409  | Resource already exists                         | Show conflict message                                                     |
| `ERR107`  | 403  | Forbidden — e.g. lesson is LOCKED               | Show "locked" state                                                       |
| `ERR17`   | 408  | Request timeout                                 | Retry with exponential backoff                                            |
| `ERR18`   | 429  | Rate limit exceeded                             | Retry after delay (respect `Retry-After` header)                          |
| `ERR19`   | 500  | Internal server error                           | Show generic error, report via `correlationId`                            |
| `ERR20`   | 404  | Route not found                                 | Check URL / API version                                                   |

---

## 4. Authentication

### 4.1 Login

**No auth required.**

```
POST /api/v1/auth/login
```

**Request body**

```json
{
  "deviceId": "device-abc-123"
}
```

**Success — HTTP 200**

```json
{
  "data": {
    "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "user": {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "deviceId": "device-abc-123",
      "displayName": null,
      "nativeLocale": null,
      "targetLanguageId": null,
      "currentLevelId": null,
      "onboardingCompletedAt": null,
      "isActive": true,
      "createdAt": "2026-05-18T00:00:00.000Z"
    }
  }
}
```

**Failure cases**

| Condition                   | HTTP | errorCode | Message                          |
| --------------------------- | ---- | --------- | -------------------------------- |
| `deviceId` missing or empty | 400  | `ERR16`   | `"deviceId should not be empty"` |

---

### 4.2 Refresh Token

Send the **refresh token** in the **request body** (not in the Authorization header).

```
POST /api/v1/auth/refresh
Content-Type: application/json
```

**Request body**

```json
{ "refreshToken": "eyJhbGc..." }
```

> ⚠️ Note: The `refreshToken` must be sent as a JSON body field — **not** as an `Authorization: Bearer` header.

**Success — HTTP 200**

```json
{
  "data": {
    "accessToken": "eyJhbGc...",
    "refreshToken": "eyJhbGc..."
  }
}
```

**Failure cases**

| Condition                       | HTTP | errorCode | Action            |
| ------------------------------- | ---- | --------- | ----------------- |
| Refresh token expired           | 401  | `ERR108`  | Redirect to login |
| Refresh token invalid / revoked | 401  | `ERR109`  | Redirect to login |

---

### 4.3 Get Current User

```
GET /api/v1/auth/me
Authorization: Bearer <accessToken>
```

**Success — HTTP 200** — full `User` object in `data`.

**Failure cases**

| Condition     | HTTP | errorCode |
| ------------- | ---- | --------- |
| No token      | 401  | `ERR15`   |
| Token expired | 401  | `ERR108`  |

---

### 4.4 Logout

```
POST /api/v1/auth/logout
Authorization: Bearer <accessToken>
```

No request body.

**Success — HTTP 200** — Client must clear stored tokens immediately.

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": { "message": "Successfully logged out" }
}
```

---

### Token Refresh Strategy

```
Any request → response 401 + errorCode ERR108
  ├─ Call POST /api/v1/auth/refresh  body: { "refreshToken": "<storedRefreshToken>" }
  │   ├─ Success → store new accessToken + refreshToken → retry original request (once)
  │   └─ Failure (ERR108 / ERR109) → clear all tokens → redirect to login
  └─ errorCode ERR15 / ERR109 → clear all tokens → redirect to login immediately
```

---

## 5. Learning Flow

### Complete Flow Overview

```
Login → (if onboardingCompletedAt null) Onboarding
  → GET /api/v1/learning/dashboard        — home screen (status, score chart, learning time)
  → GET /api/v1/learning/current-lesson   — pick up where left off
  → GET /api/v1/learning/lessons          — full lesson list with pagination
  → GET /api/v1/learning/lessons/:id      — show detail (vocab, phrases, questions)
  → POST /api/v1/conversations            — create conversation linked to lesson
  → POST /api/v1/learning/session/:convId — stream first turn (empty body)
  → [user speaks/types]
  → POST /api/v1/learning/session/:convId — send user reply
  → ... (repeat until stream_end.isFinished = true)
  → POST /api/v1/learning/session/:convId/quiz-eval — evaluate each quiz
  → POST /api/v1/learning/session/:convId/score     — finalize lesson score
  → GET /api/v1/learning/dashboard                  — refresh home screen after lesson
```

**Notes on lesson unlocking:**

- Onboarding creates 3 lessons: lesson 1 = AVAILABLE, lessons 2–3 = UPCOMING (content pre-loaded from onboarding response)
- Completing lesson N → lesson N+1 becomes AVAILABLE → lesson N+3 is generated in background via the AI engine (Section 12)
- Lessons 2 and 3 skip the Section 12 call because their content was already pre-loaded during onboarding
- And so on — always 1 AVAILABLE and future UPCOMING lessons generated ahead of time
- `GET /api/v1/learning/lessons` only returns lessons for the user's **current** learning path version. Re-onboarding creates a new path version; old lessons remain in the DB but are hidden from the list

---

### 5.1 Onboarding

Call once after login when `user.onboardingCompletedAt === null`.

```
POST /api/v1/learning/onboarding
Authorization: Bearer <accessToken>
```

**Request body**

```json
{
  "user_name": "Minh",
  "age": 25,
  "current_cefr": "A1",
  "target_cefr": "B1",
  "specific_target": "I want to be able to have business meetings in English.",
  "topics": ["business", "travel"],
  "deadline_weeks": 12,
  "study_days_per_week": 5,
  "lessons_per_week": 10,
  "persona": "friendly",
  "accent": "american",
  "feedback_style": "encouraging",
  "l1_language": "vi"
}
```

| Field                 | Type        | Required | Notes                                                                                   |
| --------------------- | ----------- | -------- | --------------------------------------------------------------------------------------- |
| `user_name`           | string      | No       | Injected into AI summary, mascot name, and conversation persona                         |
| `age`                 | int 13–99   | No       | Adjusts AI tone and topic selection                                                     |
| `targetLanguage`      | string      | **Yes**  | Target language ISO code (`"en"`, `"ja"`, `"ko"`, `"zh"`) — must match a known language |
| `current_cefr`        | enum        | **Yes**  | `A0` `A1` `A2` `B1` `B2` `C1` `C2` — must be exact value, validated server-side         |
| `target_cefr`         | enum        | No       | `A0` `A1` `A2` `B1` `B2` `C1` `C2` — must be exact value if provided, validated server-side |
| `specific_target`     | string ≤200 | No       | Free-text goal; used by LLM for lesson scoring and dimension priority                   |
| `topics`              | string[]    | No       | Topics user picks during onboarding                                                     |
| `deadline_weeks`      | int         | No       | Backend computes baseline pace and feasibility                                          |
| `study_days_per_week` | int 3–7     | No       | User selection; LLM suggests if omitted                                                 |
| `lessons_per_week`    | int 3–21    | No       | **Source of truth** for pace (replaces per-day). UI derives "~X lessons/day" from this  |
| `persona`             | string      | No       | AI mascot personality tone                                                              |
| `accent`              | string      | No       | Target accent for TTS and correction                                                    |
| `feedback_style`      | string      | No       | AI feedback tone (e.g. `"encouraging"`, `"strict"`)                                     |
| `l1_language`         | enum        | **Yes**  | Native language code — must be one of: `vi` `ja` `ko` `th` `pt` `es` `fr` `de` `hi`. Do **not** send `"en"` (English is the target language, not a native language) |

**Success — HTTP 200**

Returns the full learning path generated by the AI engine:

```json
{
  "data": {
    "user": {
      "name": "Minh",
      "currentCefr": "B1",
      "targetCefr": "C1",
      "goal": "Phỏng vấn Google SWE bằng tiếng Anh",
      "deadline": "2 months",
      "deadlineWeeks": 9,
      "l1Language": "vi",
      "targetLanguage": "en",
      "studyDaysPerWeek": 5,
      "lwRequired": 3
    },
    "totalLessonsToTarget": 30,
    "totalLessonsJourney": 150,
    "lwRequired": 3,
    "lessonsPerDay": 1,
    "selectedContexts": ["Work", "Technology", "Learning"],
    "pace": "normal",
    "levelDistribution": { "B1": 11, "B2": 10, "C1": 9 },
    "lessons": [
      {
        "order": 1,
        "lessonRef": "lesson.003",
        "lessonId": "f09f06f4-80c8-58d0-b989-edf9f3bd6d0b",
        "level": "B1",
        "phase": "Warm-up",
        "context": "Work",
        "topic": "HR & Recruitment",
        "scenarioTitle": "Tech company HR phone screen",
        "backgroundScenario": "https://static.apero.vn/content/uploads/scenario_001_composite_f19148998c.png"
      },
      {
        "order": 2,
        "lessonRef": "lesson.069",
        "lessonId": "b79f378e-a6bb-5ed1-88f7-e5b4c8a2d3f1",
        "level": "B1",
        "phase": "Warm-up",
        "context": "Work",
        "topic": "Performance & Feedback",
        "scenarioTitle": "Promotion discussion with manager",
        "backgroundScenario": null
      },
      {
        "order": 3,
        "lessonRef": "lesson.021",
        "lessonId": "c3a2d914-f7e1-5b92-a0c8-d6e4f7b2c1a9",
        "level": "B1",
        "phase": "Core",
        "context": "Work",
        "topic": "Meetings & Presentations",
        "scenarioTitle": "Leading weekly team stand-up",
        "backgroundScenario": null
      }
    ],
    "checkpoints": [
      {
        "atLesson": 1,
        "type": "phase_start",
        "message": "Workplace English kicks off"
      },
      {
        "atLesson": 5,
        "type": "level_up",
        "message": "Email basics — stepping up"
      },
      {
        "atLesson": 12,
        "type": "level_up",
        "message": "Meeting-room language preview"
      },
      {
        "atLesson": 15,
        "type": "midpoint",
        "message": "Halfway mark — growing fast"
      }
    ],
    "first3Details": [
      {
        "order": 1,
        "lessonRef": "lesson.003",
        "setup": "You are a professional HR interviewer at a tech company conducting an interview. Speak in a polite, structured, and evaluative tone. Ask the learner questions about their background, product experience, and motivation.",
        "level": "B1",
        "scenarioTitle": "Tech company HR phone screen",
        "scenarioDescription": "Today you are going to attend a job interview at a local company.",
        "timeTalk": 420,
        "timeQuiz": 210,
        "contextName": "Work",
        "topicName": "HR & Recruitment",
        "introLesson": "Hi Minh! To reach your goal of interviewing for a Google SWE position in English, let's kick off with your first lesson today. You smooth out your shirt and take a deep breath as you step into the bright, quiet lobby of the local company. The receptionist smiles and points you toward the glass meeting room where the HR manager is waiting.",
        "missions": [
          {
            "missionRef": "mission.003",
            "title": "Describe your experience or background related to HR & Recruitment.",
            "intro": null,
            "order": 1
          },
          {
            "missionRef": "mission.723",
            "title": "Explain one key idea about the HR phone screen situation.",
            "intro": null,
            "order": 2
          },
          {
            "missionRef": "mission.1442",
            "title": "Ask a follow-up question to continue the conversation.",
            "intro": null,
            "order": 3
          }
        ],
        "vocabularies": [
          {
            "vocabRef": "vocab.003",
            "vocabularyDisplay": "experience",
            "wordType": "noun",
            "definitionTarget": "knowledge gained from doing things",
            "phonetic": "/ɪkˈspɪəriəns/",
            "definitionNative": "kinh nghiệm",
            "vocabAudioUrl": "https://cdn.example.com/audio/vocab_003.mp3"
          },
          {
            "vocabRef": "vocab.004",
            "vocabularyDisplay": "requirement",
            "wordType": "noun",
            "definitionTarget": "something that is necessary",
            "phonetic": "/rɪˈkwaɪəmənt/",
            "definitionNative": "yêu cầu",
            "vocabAudioUrl": null
          },
          {
            "vocabRef": "vocab.005",
            "vocabularyDisplay": "responsibility",
            "wordType": "noun",
            "definitionTarget": "a duty to deal with something",
            "phonetic": "/rɪˌspɒnsɪˈbɪlɪti/",
            "definitionNative": "trách nhiệm",
            "vocabAudioUrl": null
          }
        ],
        "phrases": [
          {
            "phraseRef": "phrase.002",
            "text": "I would like to know more about HR & Recruitment.",
            "meaningTarget": "A polite request for more information on a subject.",
            "meaningNative": "Tôi muốn tìm hiểu thêm về Tuyển dụng nhân sự.",
            "context": null,
            "phraseAudio": "https://static.apero.vn/content/uploads/phrase_002_cc3b593a17.mp3"
          },
          {
            "phraseRef": "phrase.722",
            "text": "Could you help me with this, please?",
            "meaningTarget": "A polite request for assistance.",
            "meaningNative": "Bạn có thể giúp tôi với việc này được không?",
            "context": null,
            "phraseAudio": "https://static.apero.vn/content/uploads/phrase_722_480cbad9c9.mp3"
          },
          {
            "phraseRef": "phrase.1441",
            "text": "I understand. Thank you very much.",
            "meaningTarget": "Confirming comprehension and expressing gratitude.",
            "meaningNative": "Tôi hiểu. Cảm ơn bạn rất nhiều.",
            "context": null,
            "phraseAudio": "https://static.apero.vn/content/uploads/phrase_1441_3323f8de89.mp3"
          }
        ]
      }
    ]
  }
}
```

> **Note on audio fields in `first3Details`**:
>
> - `vocabularies[].vocabAudioUrl` — provided by the AI core OB API; `null` if the AI core has no audio for that vocab.
> - `phrases[].phraseAudio` — provided by the AI core OB API with a direct HTTPS URL. Use it as-is to play phrase audio on the OB screen.

Side effects:

- `User.currentLevelId` set to resolved CEFR level (from LLM assessment or `current_cefr` fallback)
- `User.onboardingCompletedAt` set to current time
- `User.pathVersion` incremented (starts at 1; each re-onboarding bumps it by 1)
- `UserLessonProgress` rows created: **lesson 1 = `AVAILABLE`, lessons 2–3 = `UPCOMING`** (content pre-loaded from `first3Details`). All other lessons have no row yet — they are generated one by one as the user progresses.
- `Scenario.backgroundImg` updated for each lesson from the OB API's `backgroundScenario` field — this is the source of truth for background images (not pre-seeded DB values)
- The `backgroundScenario` field **returned in the response** is NOT the OB API value: it is replaced with `Scenario.backgroundLearningPath` — the learning-path background **with mascot** seeded from the `scenario_background_with_mascot_img` CSV column. If a scenario has no `backgroundLearningPath`, the OB API value is returned as fallback.

**Re-onboarding behavior**: If the user completes onboarding again, old `UserLessonProgress` rows are preserved in the DB (not deleted). The new path gets an incremented `pathVersion`. `GET /api/v1/learning/lessons` will show only the new path's lessons. Old lesson history remains for score records.

> **Note on `currentLevel`**: The user's level is set **once** during onboarding and does NOT change automatically as the user completes lessons. It reflects the initial assessed level at time of onboarding. Use `GET /api/v1/learning/lesson-stats` to see progress counts.

**Failure cases**

| Condition | HTTP | errorCode | Message |
| --------- | ---- | --------- | ------- |
| `l1_language` not in allowed enum | 400 | `ERR16` | `"l1_language must be one of the following values: vi, ja, ko, th, pt, es, fr, de, hi"` |
| `current_cefr` not in allowed enum | 400 | `ERR16` | `"current_cefr must be one of the following values: A0, A1, A2, B1, B2, C1, C2"` |
| `target_cefr` not in allowed enum | 400 | `ERR16` | `"target_cefr must be one of the following values: A0, A1, A2, B1, B2, C1, C2"` |
| `targetLanguage` not found in DB | 400 | `ERR16` | `"Unknown language: X"` |

> If LLM assessment fails internally, the backend falls back to `current_cefr` silently — no error returned to mobile.

---

### 5.1b FunnelFox Onboarding (no auth)

Cho phép onboarding trên web (funnel) **trước khi cài app**, không cần đăng nhập:

```
POST /api/v1/learning/onboarding/funnelfox
```

Body giống [§5.1 Onboarding](#51-onboarding) **+ `email` bắt buộc**. Phản hồi là `pathData` như §5.1, không trả token. Email đã có gói đang hoạt động → `409 ERR111`.

> **Không cần API Signature**: endpoint này được miễn check signature ([§9](#9-api-signature)) — không cần gửi `x-api-signature` / `x-api-timestamp` (dành cho web funnel gọi trực tiếp). Đây là ngoại lệ duy nhất trong nhóm `/api/v1/learning/*`.

> **Toàn bộ luồng (onboarding trên funnel → mua gói → định danh trong app) xem [§13](#13-onboarding-qua-funnel--funnelfoxstripe-no-auth--sync).** Lưu ý: bước đồng bộ onboarding về app hiện đang **tắt** (xem [§13.4](#134-step-3--vào-app-đăng-nhập--nhận-diện)).

---

### 5.2 List Lessons

```
GET /api/v1/learning/lessons?page=1&limit=10
Authorization: Bearer <accessToken>
```

| Query param | Type | Default | Description           |
| ----------- | ---- | ------- | --------------------- |
| `page`      | int  | `1`     | Page number (1-based) |
| `limit`     | int  | `10`    | Items per page        |

**Success — HTTP 200**

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "data": [
      {
        "id": "fc83bce4-ea54-5cb9-abbe-10970619aad5",
        "lessonRef": "lesson.002",
        "missions": [
          {
            "id": "mission.002",
            "title": "Introduce yourself briefly and mention your role.",
            "intro": "Introduce yourself and your job role.",
            "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260520/57d24f58-fecb-4fb4-9bf4-62166e71e968/output/76f12e8a-d359-40a2-bff4-773e8477ce55/output/1779253057658_0.mp3",
            "order": 1
          },
          {
            "id": "mission.722",
            "title": "Ask one simple question about HR & Recruitment.",
            "intro": "Ask one simple question about HR.",
            "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260520/57d24f58-fecb-4fb4-9bf4-62166e71e968/output/36d07cd1-2dda-47b9-9cc9-d1cfeeeebdfc/output/1779253061404_0.mp3",
            "order": 2
          },
          {
            "id": "mission.1441",
            "title": "Use a short phrase to express a preference or feeling.",
            "intro": "Say how you feel about the job.",
            "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260520/57d24f58-fecb-4fb4-9bf4-62166e71e968/output/753519cc-18a8-44a2-aeac-489749a5e602/output/1779253059542_0.mp3",
            "order": 3
          }
        ],
        "status": "COMPLETED",
        "unlockedAt": "2026-05-20T04:52:17.470Z",
        "completedAt": "2026-05-20T08:34:09.320Z",
        "lastScore": {
          "overallScore": 38,
          "d1Pronunciation": 0,
          "d2Fluency": 100,
          "d3Grammar": 100,
          "d4Vocabulary": 100,
          "d5Task": 84,
          "d6Register": 100,
          "topTip": "Remember to ask questions to show engagement and gather information."
        },
        "scenario": {
          "id": "82b1433b-1ba5-5711-9aef-f91ab9d1c136",
          "title": "Tech company HR phone screen",
          "description": "Today you are going to attend a job interview at a local company.",
          "backgroundImg": "https://static.apero.vn/content/uploads/test_15_e4650b8956.png"
        },
        "context": {
          "id": "64c75b68-95d8-58a9-bb8b-64916c0e8e24",
          "name": "Work"
        },
        "topic": {
          "id": "37771a98-15ac-5d7c-8948-0ef70cd8a149",
          "name": "HR & Recruitment"
        },
        "checkpoint": {
          "type": "pathProgress",
          "message": "Quarter of the Way There"
        }
      },
      {
        "id": "ea2106c2-ee0e-5ddf-ab11-0dde3d40968b",
        "lessonRef": "lesson.008",
        "missions": [
          {
            "id": "mission.008",
            "title": "Introduce yourself briefly and mention your role.",
            "intro": "Introduce yourself and your role.",
            "introAudioUrl": null,
            "order": 1
          },
          {
            "id": "mission.728",
            "title": "Ask one simple question about HR & Recruitment.",
            "intro": "Ask one question about the job.",
            "introAudioUrl": null,
            "order": 2
          },
          {
            "id": "mission.1447",
            "title": "Use a short phrase to express a preference or feeling.",
            "intro": "Say how you feel about the job.",
            "introAudioUrl": null,
            "order": 3
          }
        ],
        "status": "AVAILABLE",
        "unlockedAt": "2026-05-20T08:32:01.812Z",
        "completedAt": null,
        "lastScore": null,
        "scenario": {
          "id": "fd0b7ae1-7cee-58ed-96be-1626b591b294",
          "title": "Following up after job interview",
          "description": "You attended a job interview last week and are calling to ask for an update.",
          "backgroundImg": "https://static.apero.vn/content/uploads/Tidy_desk_with_laptop_notebook_202605150908_44cf13caa9.jpeg"
        },
        "context": {
          "id": "64c75b68-95d8-58a9-bb8b-64916c0e8e24",
          "name": "Work"
        },
        "topic": {
          "id": "37771a98-15ac-5d7c-8948-0ef70cd8a149",
          "name": "HR & Recruitment"
        },
        "checkpoint": null
      },
      {
        "id": "1e721a3f-8cfc-591a-9b0d-7e5df0b82db6",
        "lessonRef": "lesson.075",
        "missions": [
          {
            "id": "mission.075",
            "title": "Describe your experience or background related to Remote Work & Teamwork.",
            "intro": "Share your remote work experience.",
            "introAudioUrl": null,
            "order": 1
          },
          {
            "id": "mission.795",
            "title": "Explain one key idea about the Onboarding a new remote team member via video call situation.",
            "intro": "Explain one onboarding idea.",
            "introAudioUrl": null,
            "order": 2
          },
          {
            "id": "mission.1514",
            "title": "Ask a follow-up question to continue the conversation.",
            "intro": "Ask a follow-up question.",
            "introAudioUrl": null,
            "order": 3
          }
        ],
        "status": "UPCOMING",
        "unlockedAt": null,
        "completedAt": null,
        "lastScore": null,
        "scenario": {
          "id": "3ba37360-438b-50ed-a801-25349dd18761",
          "title": "Remote onboarding via video call",
          "description": "Onboarding a new remote team member via video call",
          "backgroundImg": "https://static.apero.vn/content/uploads/Home_video_call_setup_desk_202605151637_4077c1b610.jpeg"
        },
        "context": {
          "id": "64c75b68-95d8-58a9-bb8b-64916c0e8e24",
          "name": "Work"
        },
        "topic": {
          "id": "4dfe6bcc-77bf-583c-ab3a-db6c4dec988a",
          "name": "Remote Work & Teamwork"
        }
      },
      {
        "id": "56570263-f376-54cf-8058-8441aae2bd53",
        "lessonRef": "lesson.039",
        "missions": [
          {
            "id": "mission.039",
            "title": "Describe your experience or background related to Emails & Communication.",
            "intro": "Write about your experience with emails.",
            "introAudioUrl": null,
            "order": 1
          },
          {
            "id": "mission.759",
            "title": "Explain one key idea about the You missed an important deadline situation.",
            "intro": "Explain how to handle a missed deadline.",
            "introAudioUrl": null,
            "order": 2
          },
          {
            "id": "mission.1478",
            "title": "Ask a follow-up question to continue the conversation.",
            "intro": "Ask a question to keep the chat going.",
            "introAudioUrl": null,
            "order": 3
          }
        ],
        "status": "UPCOMING",
        "unlockedAt": null,
        "completedAt": null,
        "lastScore": null,
        "scenario": {
          "id": "b8dc8c3d-3c6d-5d01-8164-3d2590f33c90",
          "title": "Apologising for missed deadline",
          "description": "Writing a professional email to a client about project delays",
          "backgroundImg": "https://static.apero.vn/content/uploads/A_modern_office_workspace_soft_202605141723_ab87c5eff8.jpeg"
        },
        "context": {
          "id": "64c75b68-95d8-58a9-bb8b-64916c0e8e24",
          "name": "Work"
        },
        "topic": {
          "id": "761b9261-6ed0-53f2-9b9d-ae305aab148c",
          "name": "Emails & Communication"
        }
      }
    ],
    "total": 4,
    "page": 1,
    "limit": 10
  }
}
```

**Lesson status values:**

- `AVAILABLE` — user can start this lesson now
- `UPCOMING` — next in queue, content pre-loaded but not yet playable (complete the previous lesson first)
- `LOCKED` — no content yet; will be generated when the user progresses further
- `COMPLETED` — already finished at least once

> Only lessons for the user's **current `pathVersion`** appear in this list. Initially 3 lessons appear after onboarding. The list grows as the user completes lessons and new ones are generated in background.

> **`backgroundImg`**: The value comes from the OB API's `backgroundScenario` field, which is saved to the database during onboarding. It is not a static pre-seeded value — it may be `null` for lessons whose scenario image was not returned by the OB API.

> **`lessonOrder` / `pathVersion`**: These are internal DB fields on `UserLessonProgress` used by the backend to manage lesson ordering and path versioning. They are **not** exposed in this API response.

`lastScore` is `null` for non-completed lessons. For completed lessons it contains the most recent score summary.

**`checkpoint` field**

`checkpoint` is computed from the lesson's actual score after completion — **not** from the learning path config. It appears on the lesson where a win was **first earned**.

- Only `COMPLETED` lessons can have a non-null checkpoint.
- Each lesson shows at most **1 checkpoint** — the highest-priority win earned at that lesson.
- `null` means no win was earned when this lesson was completed.

Display priority (highest shown first): `pathProgress` → `quality` → `perDim`

**`checkpoint.type` enum**

| type | Description |
| --- | --- |
| `pathProgress` | Milestone based on % of path completed |
| `quality` | Milestone based on overall lesson score |
| `perDim` | Milestone based on a specific skill dimension score |

**`checkpoint.message` values by type**

`pathProgress`:

| message | Condition |
| --- | --- |
| `Quarter of the Way There` | First time completed ≥ 25% of path |
| `Crossed the Halfway Mark` | First time completed ≥ 50% of path |
| `Three-Quarters Done` | First time completed ≥ 75% of path |
| `Reached the Finish Line` | Completed 100% of path |

`quality`:

| message | Condition |
| --- | --- |
| `Built a Solid Foundation` | First time `overallScore ≥ 60` |
| `Sharpened Your Skills` | First time `overallScore ≥ 75` |
| `Mastered the Craft` | First time `overallScore ≥ 90` |
| `Balanced Across All Skills` | First time ≥ 5/6 skill dims scored ≥ 70 in 1 lesson |
| `All-Star Lesson` | First time all 6 skill dims scored ≥ 70 in 1 lesson |
| `Made a Big Leap Forward` | First time score improved ≥ +20 vs previous lesson |

`perDim` — pattern: **First [Strong/Sharp/Perfect] [Skill]**

| Tier | dim score | Skills |
| --- | --- | --- |
| Strong (T1) | ≥ 70 | Pronunciation / Fluency / Grammar / Vocabulary / Mission / Tone |
| Sharp (T2) | ≥ 80 | Pronunciation / Fluency / Grammar / Vocabulary / Mission / Tone |
| Perfect (T3) | ≥ 90 | Pronunciation / Fluency / Grammar / Vocabulary / Mission / Tone |

Examples: `"First Strong Pronunciation"`, `"First Sharp Grammar"`, `"First Perfect Fluency"`

**Failure cases**

| Condition                | HTTP | errorCode |
| ------------------------ | ---- | --------- |
| Onboarding not completed | 400  | `ERR100`  |

---

### 5.3 Lesson Detail

```
GET /api/v1/learning/lessons/:lessonId
GET /api/v1/learning/lessons/:lessonId?source=explore   ← Explore mode (bypass LP lock)
Authorization: Bearer <accessToken>
```

| Query param | Required | Values | Notes |
|-------------|----------|--------|-------|
| `source` | No | `explore` | Bypass LP lock check — use when fetching lesson detail in Explore flow |

> **Explore content fallback** — lessons opened via Explore are usually **outside the user's LP**, so no personalized records exist yet (those are only created when the LP is generated). With `?source=explore`, if the personalized set is empty the backend falls back to the lesson's **seeded base content** per collection: `missions`, `vocabulary`, and `phrases` are returned from the lesson's master assignments instead of `[]`. **`questions` is NOT included in the fallback** — it stays `[]` until the talk session ends, exactly like LP mode (quiz records are assigned by the agent during the session). Other differences vs LP mode: lesson-level `intro` and `introAudioUrl` are **always `null`** in Explore (the personalized intro belongs to the LP journey — not shown when exploring), and fallback missions have `introAudioUrl: null` (no per-user TTS persisted).

> **Resume scoring after app exit** — always check `pendingScore` first when opening a lesson. If `pendingScore: true`, the user already finished learning (talk + all quizzes) but the lesson was never scored (e.g. app was killed right after the last quiz). **Do not restart the lesson** — call `POST /api/v1/learning/session/:pendingScoreConversationId/score` directly and show the score screen.

**Call 1 — Before session (lesson status `AVAILABLE`, session not started yet)**

`questions` is `[]` — quiz records are not assigned until the session finishes.

```json
{
  "data": {
    "id": "52a0e97f-4a34-5a4a-8313-bc721345308a",
    "lessonRef": "lesson.001",
    "intro": "Hi Cuong! To reach your goal of I want to speak confidently at work, let's kick off with your first lesson today. You smooth your shirt and take a deep breath as you walk into the bright office. The receptionist smiles and points to the waiting area. You sit down, ready to meet the HR manager.",
    "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260519/b43c58c3-866f-41c7-a21f-3e63546a204b/output/ac07b9e4-9d0b-4133-88b5-6fc8cfff47bf/output/1779178448186_0.mp3",
    "pendingScore": false,
    "pendingScoreConversationId": null,
    "timeTalk": 300,
    "timeQuiz": 150,
    "scenario": {
      "id": "82b1433b-1ba5-5711-9aef-f91ab9d1c136",
      "title": "Tech company HR phone screen",
      "description": "Today you are going to attend a job interview at a local company.",
      "descriptionAudioUrl": "https://static.apero.vn/ai-core-tts/20260604/b43c58c3-866f-41c7-a21f-3e63546a204b/output/7d1f0a2e-1c2b-4f6a-9e3d-5a8b9c0d1e2f/output/1780571229000_0.mp3",
      "backgroundImg": "https://static.apero.vn/content/uploads/test_15_e4650b8956.png"
    },
    "level": { "code": "A1", "label": "A1" },
    "missions": [
      {
        "id": "mission.001",
        "title": "Introduce yourself and describe your previous work experience briefly.",
        "intro": "Introduce yourself and your work.",
        "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260519/b43c58c3-866f-41c7-a21f-3e63546a204b/output/f66a950d-f695-4e92-b039-a0f15300c2c3/output/1779178452236_0.mp3",
        "order": 1
      },
      {
        "id": "mission.721",
        "title": "Answer why you are the right person for this job.",
        "intro": "Say why you are good for the job.",
        "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260519/b43c58c3-866f-41c7-a21f-3e63546a204b/output/9bd437ac-4923-41f5-b7e2-da35dc346e19/output/1779178454084_0.mp3",
        "order": 2
      },
      {
        "id": "mission.1440",
        "title": "Ask the interviewer about the role and team culture.",
        "intro": "Ask about the team and role.",
        "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260519/b43c58c3-866f-41c7-a21f-3e63546a204b/output/c622df05-35e7-44ae-8318-eba1c8e5d21a/output/1779178455965_0.mp3",
        "order": 3
      }
    ],
    "vocabulary": [
      {
        "id": "4134a29f-a333-508a-9719-74d3086ca9f3",
        "vocabularyDisplay": "hello",
        "wordType": "interjection",
        "definitionTarget": "a greeting when meeting someone",
        "definitionNative": "xin chào",
        "phonetic": "/həˈləʊ/",
        "audioUrl": "https://static.apero.vn/content/uploads/vocab_001_hello.mp3",
        "order": 1
      },
      {
        "id": "914acb11-b0f9-524d-81ca-6208a916a191",
        "vocabularyDisplay": "name",
        "wordType": "noun",
        "definitionTarget": "a label given to a person or thing",
        "definitionNative": null,
        "phonetic": "/neɪm/",
        "audioUrl": null,
        "order": 2
      }
    ],
    "phrases": [
      {
        "id": "45254b50-2aed-579d-9a06-9ebe88defcb2",
        "text": "Hello, nice to meet you",
        "meaningTarget": "A polite greeting when first meeting someone.",
        "meaningNative": "Xin chào, rất vui được gặp bạn",
        "audioUrl": "https://static.apero.vn/content/uploads/phrase_001_901a6a8424.mp3",
        "order": 1
      }
    ],
    "questions": []
  }
}
```

**Call 2 — After session ends** (re-call immediately after receiving `stream_end` with `isFinished: true`)

`questions` is now populated. The backend saves quiz records **before** sending `stream_end`, so this call is guaranteed to return data.

```json
{
  "data": {
    "id": "52a0e97f-4a34-5a4a-8313-bc721345308a",
    "lessonRef": "lesson.001",
    "intro": "Hi Cuong! ...",
    "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260519/b43c58c3-866f-41c7-a21f-3e63546a204b/output/ac07b9e4-9d0b-4133-88b5-6fc8cfff47bf/output/1779178448186_0.mp3",
    "pendingScore": false,
    "pendingScoreConversationId": null,
    "timeTalk": 300,
    "timeQuiz": 150,
    "scenario": { "...": "same as before" },
    "level": { "code": "A1", "label": "A1" },
    "missions": [{ "...": "same as before" }],
    "vocabulary": [{ "...": "same as before" }],
    "phrases": [{ "...": "same as before" }],
    "questions": [
      {
        "id": "quiz.001",
        "type": "MCQ",
        "order": 0,
        "prompt": "Which word means a place people travel to?",
        "payload": {
          "options": ["destination", "navigation", "congestion", "heritage"],
          "correctIndex": 0
        },
        "quizTime": 30
      },
      {
        "id": "quiz.002",
        "type": "READ_ALOUD",
        "order": 1,
        "prompt": null,
        "payload": {
          "options": [],
          "promptDisplay": "I understand. Thank you very much."
        },
        "quizTime": 30
      },
      {
        "id": "quiz.003",
        "type": "SENTENCE_BUILD",
        "order": 2,
        "prompt": null,
        "payload": {
          "wordGiven": ["navigate", "infrastructure", "congestion"],
          "examples": [
            "Navigate is a key concept in this area.",
            "Infrastructure is a key concept in this area."
          ]
        },
        "quizTime": 45
      }
    ]
  }
}
```

> **`questions[].id`** = quiz ref (e.g. `"quiz.001"`) — matches items in `selectedQuizIds` from the SSE stream 1:1. Use `questions[].id` as `quiz_id` when calling `POST /api/v1/learning/session/:convId/quiz-eval`.

**Call 3 — Re-open lesson after learning finished but score not called yet (`pendingScore: true`)**

User finished the talk + answered every quiz (last quiz-eval returned `allQuizCompleted: true`), then killed the app before `POST /score`. On re-entry the lesson detail flags the unscored session:

```json
{
  "data": {
    "id": "52a0e97f-4a34-5a4a-8313-bc721345308a",
    "lessonRef": "lesson.001",
    "intro": "Hi Cuong! ...",
    "introAudioUrl": "https://static.apero.vn/ai-core-tts/.../1779178448186_0.mp3",
    "pendingScore": true,
    "pendingScoreConversationId": "8aff6f31-49b2-4441-9af2-0d5f4efbac6a",
    "timeTalk": 300,
    "timeQuiz": 150,
    "scenario": { "...": "same as before" },
    "level": { "code": "A1", "label": "A1" },
    "missions": [{ "...": "same as before" }],
    "vocabulary": [{ "...": "same as before" }],
    "phrases": [{ "...": "same as before" }],
    "questions": [{ "...": "same as Call 2" }]
  }
}
```

FE flow for this case:

```
GET /lessons/:id → pendingScore: true
  → KHÔNG cho user học lại
  → POST /api/v1/learning/session/8aff6f31-49b2-4441-9af2-0d5f4efbac6a/score
  → show score screen → lesson chuyển COMPLETED, unlock bài tiếp theo
```

After scoring succeeds, the next `GET /lessons/:id` returns `pendingScore: false`, `pendingScoreConversationId: null`.

**Field reference**

| Field                           | Description                                                                                                                                       |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| `intro`                         | Personalized lesson introduction text generated by the OB API                                                                                     |
| `introAudioUrl`                 | TTS audio URL for `intro` (`null` until generated — see note below)                                                                               |
| `pendingScore`                  | `true` = lesson **learned but not scored yet** — talk finished + every quiz answered (`allQuizCompleted: true` on the last quiz-eval) but `POST /session/:convId/score` has not been called. FE must call score with `pendingScoreConversationId`. `false` = nothing to score (not learned yet, or already scored) |
| `pendingScoreConversationId`    | Conversation to pass to `POST /api/v1/learning/session/:convId/score` when `pendingScore: true` — `null` otherwise                                |
| `missions[].intro`              | Personalized mission introduction text                                                                                                            |
| `missions[].introAudioUrl`      | TTS audio URL for the mission `intro` (`null` until generated)                                                                                    |
| `timeTalk`                      | Total seconds allocated for the conversation phase (null = no limit)                                                                              |
| `timeQuiz`                      | Total seconds allocated for the quiz phase (null = no limit)                                                                                      |
| `scenario.backgroundImg`        | URL for scenario background image; sourced from OB API's `backgroundScenario` field saved during onboarding (`null` if OB API did not return one) |
| `scenario.descriptionAudioUrl`  | TTS audio URL for `scenario.description` (`null` until generated, or if `description` is null — see TTS note below)                                |
| `vocabulary[].definitionTarget` | English definition of the word                                                                                                                    |
| `vocabulary[].definitionNative` | Definition in the user's native language — `null` if not stored                                                                                   |
| `vocabulary[].phonetic`         | IPA phonetic string (e.g. `"/həˈləʊ/"`) — `null` if not available                                                                                 |
| `vocabulary[].audioUrl`         | TTS audio URL for pronunciation (`null` if not yet generated)                                                                                     |
| `phrases[].meaningTarget`       | English meaning/context of the phrase — `null` if not stored                                                                                      |
| `phrases[].meaningNative`       | Meaning in the user's native language — `null` if not stored                                                                                      |
| `phrases[].audioUrl`            | Audio URL for the phrase (`null` if not set)                                                                                                      |
| `questions[].id`                | Quiz ref (e.g. `"quiz.001"`) — matches items in `selectedQuizIds`; use as `quiz_id` in quiz-eval                                                  |
| `questions[].quizTime`          | Seconds per individual quiz (null = no limit)                                                                                                     |
| `questions[].type`              | `MCQ` / `READ_ALOUD` / `SENTENCE_BUILD`                                                                                                           |
| `questions[].prompt`            | Optional display prompt shown above the quiz (null if not set)                                                                                    |
| `questions[].payload`           | Type-specific quiz data (see below)                                                                                                               |

> **TTS audio generation for `introAudioUrl`**
>
> Audio is generated via the TTS service on-demand, and the URL is cached in the database after first generation.
>
> - **`scenario.descriptionAudioUrl`**: generated **synchronously** on the first `GET /api/v1/learning/lessons/:id` call that finds it missing, then cached **on the Scenario row** — the scenario description is shared content, so it is generated once and every user (and every lesson reusing the scenario) gets the same URL.
> - **Lessons 1–3** (pre-populated at onboarding): TTS is generated **synchronously** on the first `GET /api/v1/learning/lessons/:id` call. The response waits for audio before returning — subsequent calls return the cached URL instantly.
> - **Lesson 4+** (populated when the previous lesson completes): TTS is triggered **asynchronously** (fire-and-forget) in the background when lesson content is populated. The URL may be `null` on the very first `GET /api/v1/learning/lessons/:id` call if generation hasn't finished yet. Mobile should handle `null` gracefully (e.g. hide the play button or show a loading state).
> - **On TTS failure**: the field remains `null`, generation is not retried automatically. The server logs a warning. Mobile must handle `null` on all audio fields.

**Quiz payload shapes by type**

`MCQ`:

```json
{ "options": ["string", ...], "correctIndex": 0 }
```

> `correctIndex` is 0-based. Use it to highlight the correct answer after the user submits.

`READ_ALOUD`:

```json
{ "options": [], "promptDisplay": "sentence to read aloud" }
```

`SENTENCE_BUILD`:

```json
{ "wordGiven": ["word1", "word2", ...], "examples": ["example sentence 1", ...] }
```

**Failure cases**

| Condition                                                   | HTTP | errorCode |
| ----------------------------------------------------------- | ---- | --------- |
| `lessonId` does not exist                                   | 404  | `ERR24`   |
| Lesson exists but status is `LOCKED` or `UPCOMING`          | 403  | `ERR107`  |
| Lesson exists but not assigned to user's learning path      | 403  | `ERR107`  |

---

### 5.4 Session (SSE Streaming)

#### Create Conversation

Before starting a session, create a conversation linked to the lesson:

```
POST /api/v1/conversations
Authorization: Bearer <accessToken>
Content-Type: application/json
```

**Request body**

```json
{ "lessonId": "52a0e97f-4a34-5a4a-8313-bc721345308a" }
```

| Field      | Type   | Required | Description                              |
| ---------- | ------ | -------- | ---------------------------------------- |
| `lessonId` | string | **Yes**  | ID of the lesson to link                 |
| `title`    | string | No       | Custom title (auto-generated if omitted) |
| `source`   | string | No       | `LP` (default) hoặc `EXPLORE` — dùng `EXPLORE` khi tạo session từ tab Explore |

**Success — HTTP 201**

```json
{
  "data": {
    "id": "3b1e7d22-4f8a-4c2b-9e01-7a6f8b2d5c90",
    "title": "Lesson session",
    "lessonId": "52a0e97f-4a34-5a4a-8313-bc721345308a",
    "providerThreadId": "thread_abc123xyz",
    "userId": "550e8400-e29b-41d4-a716-446655440000",
    "createdAt": "2026-05-19T10:00:00.000Z",
    "updatedAt": "2026-05-19T10:00:00.000Z"
  }
}
```

> Save `data.id` as `conversationId` — used for all subsequent session calls.

**Failure cases**

| Condition                                              | HTTP | errorCode |
| ------------------------------------------------------ | ---- | --------- |
| `lessonId` does not exist                              | 404  | `ERR24`   |
| Lesson exists but status is `LOCKED` or `UPCOMING`     | 403  | `ERR107`  |
| Lesson exists but not in user's learning path          | 403  | `ERR107`  |

---

**Session turn endpoint:**

```
POST /api/v1/learning/session/:conversationId
Authorization: Bearer <accessToken>
Content-Type: application/json
Accept: text/event-stream
```

**Request body**

| Turn                     | Body                                                          | Notes                                                                       |
| ------------------------ | ------------------------------------------------------------- | --------------------------------------------------------------------------- |
| Opening (first call)     | `{}`                                                          | Omit `message` — AI sends first greeting                                    |
| User reply               | `{ "message": "I worked at ABC Corp for 2 years." }`          |                                                                             |
| With pronunciation audio | `{ "message": "Hello", "audioUrl": "uploads/recording.mp3" }` | Upload audio first via presigned URL; use the `key` from presigned response |

**Request body fields**

| Field      | Type   | Required | Description                                                                                                         |
| ---------- | ------ | -------- | ------------------------------------------------------------------------------------------------------------------- |
| `message`  | string | No       | User reply text. Omit completely on the opening turn — the AI sends the first greeting automatically                |
| `audioUrl` | string | No       | S3 key from a presigned upload (e.g. `"uploads/recording.mp3"`). Stored for pronunciation scoring in the transcript |

---

**SSE wire format**

Each event is a standard SSE frame. Below is a complete raw dump of one turn (opening turn, empty body):

```
id: 1748000000000-0
event: stream_chunk
data: {"type":"stream_chunk","stepIndex":1,"operationId":"a1b2c3d4-0001","timestamp":1748000000000,"data":{"chunkType":"text","content":"Welcome! "}}

id: 1748000000001-0
event: stream_chunk
data: {"type":"stream_chunk","stepIndex":1,"operationId":"a1b2c3d4-0001","timestamp":1748000000001,"data":{"chunkType":"text","content":"Can you introduce yourself and tell me about your experience?"}}

id: 1748000000002-0
event: lesson_turn
data: {"type":"lesson_turn","stepIndex":2,"operationId":"a1b2c3d4-0001","timestamp":1748000000002,"data":{"botText":"Welcome! Can you introduce yourself and tell me about your experience?","situation":"The interviewer greets the candidate and opens with a standard introduction question.","npcLines":[{"emotion":"friendly_warm","action":"wave_greeting","pace":"slow","emphasis":["Welcome"]}],"correction":null,"hint":"Try to mention your name, current role, and years of experience.","displayMissions":[],"flags":{"isFinished":false,"missionMoment":false,"missionMomentTitle":null,"justCompleted":[]},"progress":{"completed":0,"total":3},"selectedQuizIds":[],"phase":"lesson"}}

id: 1748000000003-0
event: tts_ready
data: {"type":"tts_ready","stepIndex":3,"operationId":"a1b2c3d4-0001","timestamp":1748000000003,"data":{"audioUrl":"https://static.apero.vn/ai-core-tts/20260519/b43c58c3/output/abc123_0.mp3"}}

id: 1748000000004-0
event: stream_end
data: {"type":"stream_end","stepIndex":4,"operationId":"a1b2c3d4-0001","timestamp":1748000000004,"data":{"text":"Welcome! Can you introduce yourself and tell me about your experience?","audioUrl":"https://static.apero.vn/ai-core-tts/20260519/b43c58c3/output/abc123_0.mp3","isFinished":false,"selectedQuizIds":[]}}

```

---

**Event: `stream_chunk`** — AI text streaming in real time

```json
{
  "type": "stream_chunk",
  "stepIndex": 1,
  "data": {
    "chunkType": "text",
    "content": "Nice to meet you! "
  }
}
```

→ Append `content` to the chat bubble as it arrives.

---

**Event: `lesson_turn`** — AI turn fully complete

```json
{
  "type": "lesson_turn",
  "stepIndex": 5,
  "data": {
    "botText": "Nice to meet you, Nauy. To start our conversation, could you briefly describe your most recent role and what your main responsibilities were?",
    "situation": "The interviewer greets the candidate and opens with a standard introduction question.",
    "npcLines": [
      {
        "emotion": "friendly_warm",
        "action": "wave_greeting",
        "pace": "slow",
        "emphasis": ["Nice to meet you"]
      },
      {
        "emotion": "attentive_listening",
        "action": "lean_in_attention",
        "pace": "slow",
        "emphasis": ["role", "responsibilities"]
      }
    ],
    "correction": null,
    "hint": "In my last job, I answered emails and helped customers every day. I am good at talking to people.",
    "displayMissions": [],
    "flags": {
      "isFinished": false,
      "missionMoment": true,
      "missionMomentTitle": "Tell the interviewer what your last job was",
      "justCompleted": ["mission.001"]
    },
    "progress": {
      "completed": 1,
      "total": 3
    },
    "selectedQuizIds": [],
    "phase": "lesson"
  }
}
```

When the lesson conversation phase ends (`flags.isFinished: true`):

```json
{
  "type": "lesson_turn",
  "stepIndex": 12,
  "data": {
    "botText": "Great job! You've completed all the missions. Let's test what you've learned.",
    "situation": "The interview is wrapping up.",
    "npcLines": [
      {
        "emotion": "happy",
        "action": "clapping",
        "pace": "normal",
        "emphasis": ["Great job"]
      }
    ],
    "correction": null,
    "hint": null,
    "displayMissions": [],
    "flags": {
      "isFinished": true,
      "missionMoment": false,
      "missionMomentTitle": null,
      "justCompleted": ["mission.003"]
    },
    "progress": {
      "completed": 3,
      "total": 3
    },
    "selectedQuizIds": ["quiz.001", "quiz.002", "quiz.003"],
    "phase": "lesson"
  }
}
```

| Field                 | Description                                                           |
| --------------------- | --------------------------------------------------------------------- |
| `botText`                  | The AI's response text (always present)                                      |
| `situation`                | Narrative context for the current turn                                       |
| `npcLines`                 | Per-sentence NPC expression/animation data — array of `{ emotion, action, pace, emphasis[] }` |
| `correction`               | Feedback on the user's previous message (null on first turn)                 |
| `hint`                     | Suggestion to guide the user's next response (null if not applicable)        |
| `displayMissions`          | User-friendly mission descriptions (array; populated on the first turn)      |
| `flags.isFinished`         | `true` when conversation phase ends and quiz should start                    |
| `flags.missionMoment`      | `true` when the turn is a moment where the user can complete a mission       |
| `flags.missionMomentTitle` | Title of the mission moment (string when `missionMoment: true`, else `null`) |
| `flags.justCompleted`      | Mission IDs completed this turn, e.g. `["mission.001"]` (empty `[]` if none) |
| `progress.completed`       | Number of missions completed so far                                          |
| `progress.total`           | Total number of missions in this lesson                                      |
| `selectedQuizIds`          | List of quiz refs to present — populated when `isFinished: true`             |
| `phase`                    | Current phase (`"lesson"`)                                                   |

---

**Event: `tts_ready`** — TTS audio ready to play

```json
{
  "type": "tts_ready",
  "stepIndex": 6,
  "data": {
    "audioUrl": "https://static.apero.vn/ai-core-tts/20260518/abc123.mp3"
  }
}
```

→ Play audio. `audioUrl` is a full HTTPS URL — use it directly.

---

**Event: `tts_error`** — TTS synthesis failed _(non-fatal)_

```json
{
  "type": "tts_error",
  "stepIndex": 6,
  "data": {
    "code": "TTS_FAILED",
    "reason": "No audio returned",
    "retryable": true
  }
}
```

→ Show text from `lesson_turn.botText` only. Do **not** block UX.

---

**Event: `tts_timeout`** — TTS timed out _(non-fatal)_

```json
{
  "type": "tts_timeout",
  "stepIndex": 6,
  "data": {
    "code": "TIMEOUT",
    "reason": "TTS request timed out",
    "retryable": true
  }
}
```

→ Same as `tts_error`: fall back to text.

---

**Event: `stream_end`** — Turn fully complete, all events sent

```json
{
  "type": "stream_end",
  "stepIndex": 7,
  "data": {
    "text": "Nice to meet you! Can you introduce yourself?",
    "audioUrl": "https://static.apero.vn/ai-core-tts/20260518/abc123.mp3",
    "isFinished": false,
    "selectedQuizIds": []
  }
}
```

> `text` and `audioUrl` are omitted if no bot response was generated. `audioUrl` is a full HTTPS URL — use it directly.

When `isFinished: true`:

```json
{
  "type": "stream_end",
  "data": {
    "text": "Great job! Let's test what you've learned.",
    "audioUrl": "https://static.apero.vn/ai-core-tts/20260518/xyz789.mp3",
    "isFinished": true,
    "selectedQuizIds": ["quiz.001", "quiz.002", "quiz.003"]
  }
}
```

→ Re-call `GET /api/v1/learning/lessons/:id` — `questions[]` is now populated. Match each quiz by `questions[].id` (= quiz ref = item in `selectedQuizIds`). Enable the "Start Quiz" button.

If `reason: "timeout"` is also present, the lesson ended due to `timeTalk` expiry (not normal completion):

```json
{
  "type": "stream_end",
  "data": {
    "isFinished": true,
    "selectedQuizIds": ["quiz.001", "quiz.002", "quiz.003"],
    "reason": "timeout"
  }
}
```

→ Handle identically — proceed to quiz phase using `selectedQuizIds`.

---

**Event: `error`** — Fatal stream error

```json
{
  "type": "error",
  "stepIndex": 0,
  "data": {
    "message": "Conversation not found"
  }
}
```

→ Show error, close stream.

---

**Complete session flow example** — one full lesson from open to finish

```
── Turn 1: Opening (empty body) ──────────────────────────────────────────────
POST /api/v1/learning/session/3b1e7d22   body: {}

← event: stream_chunk   data: {"type":"stream_chunk","stepIndex":1,"data":{"chunkType":"text","content":"Welcome! "}}
← event: stream_chunk   data: {"type":"stream_chunk","stepIndex":1,"data":{"chunkType":"text","content":"Can you introduce yourself?"}}
← event: lesson_turn    data: {
    "type": "lesson_turn",
    "stepIndex": 2,
    "data": {
      "botText": "Welcome! Can you introduce yourself and tell me about your experience?",
      "situation": "The interviewer greets the candidate and opens with a standard introduction question.",
      "npcLines": [{ "emotion": "friendly_warm", "action": "wave_greeting", "pace": "slow", "emphasis": ["Welcome"] }],
      "correction": null,
      "hint": "Try to mention your name, current role, and years of experience.",
      "displayMissions": ["Introduce yourself.", "Describe your experience.", "Ask about the role."],
      "flags": { "isFinished": false, "missionMoment": false, "missionMomentTitle": null, "justCompleted": [] },
      "progress": { "completed": 0, "total": 3 },
      "selectedQuizIds": [],
      "phase": "lesson"
    }
  }
← event: tts_ready      data: {"type":"tts_ready","stepIndex":3,"data":{"audioUrl":"https://static.apero.vn/ai-core-tts/20260519/abc123.mp3"}}
← event: stream_end     data: {"type":"stream_end","stepIndex":4,"data":{"text":"Welcome! Can you introduce yourself?","audioUrl":"https://static.apero.vn/ai-core-tts/20260519/abc123.mp3","isFinished":false,"selectedQuizIds":[]}}

── Turn 2: User reply ────────────────────────────────────────────────────────
POST /api/v1/learning/session/3b1e7d22   body: {"message":"Hi, I'm Minh. I've worked in HR for 3 years."}

← event: stream_chunk   data: {"type":"stream_chunk","stepIndex":1,"data":{"chunkType":"text","content":"Great introduction! "}}
← event: lesson_turn    data: {
    "type": "lesson_turn",
    "stepIndex": 2,
    "data": {
      "botText": "Great introduction, Minh! Why do you think you're the right fit for this role?",
      "situation": "The interviewer follows up on the self-introduction.",
      "npcLines": [{ "emotion": "attentive_listening", "action": "lean_in_attention", "pace": "normal", "emphasis": ["right fit"] }],
      "correction": "Small tip: say 'I have worked' instead of 'I've worked' for a more formal tone.",
      "hint": "Focus on your specific HR skills and how they match the job requirements.",
      "displayMissions": [],
      "flags": { "isFinished": false, "missionMoment": true, "missionMomentTitle": "Tell the interviewer what your last job was", "justCompleted": ["mission.001"] },
      "progress": { "completed": 1, "total": 3 },
      "selectedQuizIds": [],
      "phase": "lesson"
    }
  }
← event: tts_ready      data: {"type":"tts_ready","stepIndex":3,"data":{"audioUrl":"https://static.apero.vn/ai-core-tts/20260519/def456.mp3"}}
← event: stream_end     data: {"type":"stream_end","stepIndex":4,"data":{"text":"Great introduction...","audioUrl":"https://static.apero.vn/ai-core-tts/20260519/def456.mp3","isFinished":false,"selectedQuizIds":[]}}

── Turn N: Final turn — all missions complete ────────────────────────────────
POST /api/v1/learning/session/3b1e7d22   body: {"message":"Thank you so much for this opportunity!"}

← event: stream_chunk   ...
← event: lesson_turn    data: {
    "type": "lesson_turn",
    "stepIndex": 2,
    "data": {
      "botText": "Fantastic work today! You've completed all the missions. Let's test what you've learned.",
      "situation": "The interview wraps up successfully.",
      "npcLines": [{ "emotion": "happy", "action": "clapping", "pace": "normal", "emphasis": ["Well done"] }],
      "correction": null,
      "hint": null,
      "displayMissions": [],
      "flags": { "isFinished": true, "missionMoment": false, "missionMomentTitle": null, "justCompleted": ["mission.003"] },
      "progress": { "completed": 3, "total": 3 },
      "selectedQuizIds": ["quiz.001", "quiz.002", "quiz.003"],
      "phase": "lesson"
    }
  }
← event: tts_ready      data: {"type":"tts_ready","stepIndex":3,"data":{"audioUrl":"https://static.apero.vn/ai-core-tts/20260519/ghi789.mp3"}}
← event: stream_end     data: {
    "type": "stream_end",
    "stepIndex": 4,
    "data": {
      "text": "Fantastic work today! ...",
      "audioUrl": "https://static.apero.vn/ai-core-tts/20260519/ghi789.mp3",
      "isFinished": true,
      "selectedQuizIds": ["quiz.001", "quiz.002", "quiz.003"]
    }
  }

→ Re-call GET /api/v1/learning/lessons/:id — `questions[]` is now populated with quiz data
→ Match each quiz: `questions[].id` (= quiz ref) corresponds 1:1 to items in `selectedQuizIds`
→ Use `questions[].id` as `quiz_id` in POST /api/v1/learning/session/:convId/quiz-eval for each quiz
→ Call POST /api/v1/learning/session/:convId/score to finalize

── Alternative: timeTalk expired ────────────────────────────────────────────
POST /api/v1/learning/session/3b1e7d22   body: {"message":"One more question?"}

← event: lesson_turn    data: {"type":"lesson_turn","stepIndex":0,"data":{"flags":{"isFinished":true},"selectedQuizIds":["quiz.001","quiz.002","quiz.003"],"reason":"timeout"}}
← event: stream_end     data: {"type":"stream_end","stepIndex":1,"data":{"isFinished":true,"selectedQuizIds":["quiz.001","quiz.002","quiz.003"],"reason":"timeout"}}

→ `reason: "timeout"` identifies timer expiry vs normal completion — proceed to quiz phase using `selectedQuizIds`

── Re-call after the conversation already finished ──────────────────────────
POST /api/v1/learning/session/3b1e7d22   body: {} (or with a message — same result)

← event: lesson_turn    data: {"type":"lesson_turn","stepIndex":0,"data":{"flags":{"isFinished":true},"selectedQuizIds":["quiz.001","quiz.002","quiz.003"],"reason":"timeout"}}
← event: stream_end     data: {"type":"stream_end","stepIndex":1,"data":{"isFinished":true,"selectedQuizIds":["quiz.001","quiz.002","quiz.003"],"reason":"timeout"}}

→ Once a conversation has finished (timeout OR normal completion), every
  subsequent call — including the empty-body opening turn — replays the
  finished state. The backend does NOT generate a new assistant turn and does
  NOT persist the message. `reason` is "timeout" or "completed".
→ `selectedQuizIds` on replay is re-read from the persisted quiz assignments —
  same list as the original finish event and as
  GET /api/v1/learning/session/:convId/quizzes. (Previously replay returned
  `[]` — fixed 2026-06-06.) Empty `[]` only when the lesson truly has no quiz.
```

> **Talk-expiry check applies to every call** — including the empty-body
> opening turn. (Previously only message turns were checked, so an empty-body
> call after expiry could still generate a new assistant turn.)

> **`audioUrl`** in `tts_ready` and `stream_end` is a full HTTPS URL — use it directly.

**HTTP status note:** The session endpoint returns **HTTP 201** (not 200) when the stream opens successfully. Always accept both 200 and 201 as valid.

**Failure cases**

For most errors the server returns **HTTP 201** and immediately emits an SSE `error` event — the stream opens but carries the error payload:

```
id: 1748000000000-0
event: error
data: {"type":"error","stepIndex":0,"operationId":"<uuid>","data":{"message":"Conversation not found"},"timestamp":1748000000000}
```

Listen for `event: error` on the SSE stream and treat it as a failure regardless of the HTTP status code.

| Condition                            | Delivery       | Notes                                |
| ------------------------------------ | -------------- | ------------------------------------ |
| Conversation not found               | SSE error event | `data.message`: "Conversation not found" |
| Conversation has no lesson linked    | SSE error event | `data.message`: validation error      |
| Lesson is LOCKED                     | HTTP 403        | `errorCode: ERR107` (pre-stream)     |
| Lesson has no `lessonRef` configured | SSE error event | Internal config issue                |
| No auth token                        | HTTP 401        | `errorCode: ERR15` (pre-stream)      |

---

**SSE client pseudocode**

```swift
// iOS example (URLSession EventSource)
let request = URLRequest(url: sessionURL)
request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
request.httpMethod = "POST"
request.httpBody = try JSONEncoder().encode(body)

eventSource.onEvent { event in
  let parsed = try JSONDecoder().decode(StreamEvent.self, from: event.data)
  switch parsed.type {
  case "stream_chunk":
    appendTextChunk(parsed.data.content)
  case "lesson_turn":
    updateBotTurn(parsed.data)           // botText, correction, hint, progress
  case "tts_ready":
    playAudio(parsed.data.audioUrl)   // full HTTPS URL, use directly
  case "tts_error", "tts_timeout":
    showTextOnly()                       // non-fatal, do not block
  case "stream_end":
    finalizeText(parsed.data.text)
    if parsed.data.isFinished {
      // Quiz records are saved server-side BEFORE stream_end is sent.
      // Re-fetch lesson detail here — questions[] is now populated.
      // questions[].id == quiz ref == item in selectedQuizIds
      let detail = await getLessonDetail(lessonId)
      showQuizScreen(quizIds: parsed.data.selectedQuizIds, questions: detail.questions)
    } else {
      enableUserInput()
    }
  case "error":
    showError(parsed.data.message)
    closeStream()
  }
}
```

---

### 5.4b Talk Timer Start / End (pause/resume)

> **Đây là cặp API PHỤ, chỉ phục vụ việc dừng giữa chừng.** Timer **bắt đầu thực sự vẫn theo luồng cũ**: user gửi message đầu tiên qua `POST /session/:convId` ([§5.4](#54-session-sse-streaming)). `talk/end` để pause khi user rời màn hình giữa chừng, `talk/start` để resume phần thời gian còn lại — `talk/start` khi chưa từng bắt đầu là **no-op**.

Talk timer đo **tổng thời gian talk thực tế** của conversation, cộng dồn qua các lượt pause/resume. Ví dụ `timeTalk` 300s: user talk 200s rồi pause → resume chỉ đếm tiếp 100s còn lại.

> ⚠️ **Bot độc thoại KHÔNG đốt giờ (by design, xác nhận lại 2026-06-06):** chừng nào user **chưa gửi message đầu tiên**, đồng hồ đứng yên — kể cả khi bot đã nói nhiều lượt (opening turn + các lượt re-prompt khi user im lặng đều là turn body rỗng, không start timer). Vì vậy chuỗi *"vào lesson → bot nói vài phút → user vẫn im lặng → `talk/end` → `talk/start`"* sẽ trả `status: "notStarted"`, `remainingSec` = nguyên `timeTalkSec` — **đây không phải bug**. FE cần tự xử lý timeout-im-lặng phía client trong giai đoạn user chưa nói (đếm số lần re-prompt / hiển thị countdown riêng nếu muốn). Đồng hồ backend chỉ bắt đầu từ message user đầu tiên; từ đó trở đi im lặng MỚI bị tính giờ (timer chạy liên tục tới khi `talk/end`/hết giờ).

Cả hai endpoint **idempotent theo trạng thái** — gọi ở trạng thái không phù hợp sẽ no-op và trả trạng thái hiện tại (không lỗi):

| Trạng thái hiện tại | `talk/start` | `talk/end` |
|---|---|---|
| `notStarted` | **no-op** → `notStarted` (timer chỉ start khi user gửi message đầu, [§5.4](#54-session-sse-streaming)) | no-op → `notStarted` |
| `running` | no-op → `running` | chốt sổ + dừng → `pending` |
| `pending` | resume phần còn lại → `running` | no-op → `pending` |
| `expired` | no-op → `expired` (FE chuyển sang phase quiz) | no-op → `expired` |

> **Trạng thái terminal `finished`** — khi lesson **học xong trọn vẹn** (SSE `isFinished: true` không kèm `reason: "timeout"`), BE set `talkStatus: "finished"` và chốt sổ nốt `elapsedSec`. FE sẽ **không bao giờ thấy** giá trị này qua 2 API talk: conversation đã kết thúc nên cả `talk/start` lẫn `talk/end` đều trả `400 ERR100 "Conversation already finished"`. Phân biệt lý do kết thúc luôn dùng `reason` trong SSE (`"timeout"` = hết giờ; không có / replay trả `"completed"` = học xong) — không dựa vào `talkStatus`.

Cả hai trả về cùng shape `data`:

| Field | Type | Description |
|---|---|---|
| `status` | string | `notStarted` \| `running` \| `pending` (đã pause) \| `expired` (hết giờ) \| `finished` (học xong — không xuất hiện ở 2 API này, xem ghi chú dưới bảng trạng thái) |
| `timeTalkSec` | number | Tổng giây cho phase talk (`lesson.timeTalk`) |
| `elapsedSec` | number | Tổng giây đã talk thực tế, cộng dồn qua các lượt (gồm cả lượt đang chạy) |
| `remainingSec` | number | Số giây còn lại (`timeTalkSec − elapsedSec`, tối thiểu 0) |

#### Start / Resume Talk Timer

```
POST /api/v1/learning/session/:conversationId/talk/start
```

Auth required. Body rỗng. **Resume** phần thời gian **còn lại** sau khi pause (`pending` → `running`). Không dùng để bắt đầu lần đầu — khi `notStarted` API này no-op, timer chỉ thực sự start khi user gửi message đầu tiên ([§5.4](#54-session-sse-streaming)).

**Response — resume sau pause (đã talk 200s/300s, đếm tiếp 100s) (HTTP 201)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "status": "running",
    "timeTalkSec": 300,
    "elapsedSec": 200,
    "remainingSec": 100
  },
  "timestamp": "2026-06-06T08:05:00.000Z",
  "path": "/api/v1/learning/session/3f2b.../talk/start",
  "traceId": "f4d1..."
}
```

**Response — đã hết giờ (không tạo lại giờ, FE chuyển sang phase quiz)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "status": "expired",
    "timeTalkSec": 300,
    "elapsedSec": 300,
    "remainingSec": 0
  },
  "timestamp": "2026-06-06T08:10:00.000Z",
  "path": "/api/v1/learning/session/3f2b.../talk/start",
  "traceId": "f4d1..."
}
```

**Response — chưa từng bắt đầu (no-op, timer chỉ start khi user gửi message đầu tiên)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "status": "notStarted",
    "timeTalkSec": 300,
    "elapsedSec": 0,
    "remainingSec": 300
  },
  "timestamp": "2026-06-06T07:55:00.000Z",
  "path": "/api/v1/learning/session/3f2b.../talk/start",
  "traceId": "f4d1..."
}
```

**Failure cases**

| HTTP | errorCode | message | Khi nào |
|---|---|---|---|
| 400 | `ERR100` | `Conversation already finished` | Conversation đã kết thúc (học xong/đã chấm điểm) |
| 400 | `ERR100` | `Lesson has no timeTalk configured` | Lesson không giới hạn giờ talk (`timeTalk` null) |
| 401 | `ERR15` | `Unauthorized` | Thiếu/sai token |
| 404 | `ERR24` | `Conversation not found` | Conversation không tồn tại / không thuộc user |

#### End / Pause Talk Timer

```
POST /api/v1/learning/session/:conversationId/talk/end
```

Auth required. Body rỗng. Chốt sổ số giây đã talk của lượt hiện tại vào tổng `elapsedSec` và dừng đếm giờ.

**Response — pause thành công (HTTP 201)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "status": "pending",
    "timeTalkSec": 300,
    "elapsedSec": 200,
    "remainingSec": 100
  },
  "timestamp": "2026-06-06T08:03:20.000Z",
  "path": "/api/v1/learning/session/3f2b.../talk/end",
  "traceId": "f4d1..."
}
```

**Response — end đúng lúc hết giờ (timer đã fire trước đó)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "status": "expired",
    "timeTalkSec": 300,
    "elapsedSec": 300,
    "remainingSec": 0
  },
  "timestamp": "2026-06-06T08:05:00.000Z",
  "path": "/api/v1/learning/session/3f2b.../talk/end",
  "traceId": "f4d1..."
}
```

**Response — end khi chưa start (no-op)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "status": "notStarted",
    "timeTalkSec": 300,
    "elapsedSec": 0,
    "remainingSec": 300
  },
  "timestamp": "2026-06-06T08:00:00.000Z",
  "path": "/api/v1/learning/session/3f2b.../talk/end",
  "traceId": "f4d1..."
}
```

**Failure cases**

| HTTP | errorCode | message | Khi nào |
|---|---|---|---|
| 400 | `ERR100` | `Conversation already finished` | Conversation đã kết thúc (học xong/đã chấm điểm) |
| 400 | `ERR100` | `Lesson has no timeTalk configured` | Lesson không giới hạn giờ talk (`timeTalk` null) |
| 401 | `ERR15` | `Unauthorized` | Thiếu/sai token |
| 404 | `ERR24` | `Conversation not found` | Conversation không tồn tại / không thuộc user |

#### Lưu ý tích hợp

**Chat khi đang `pending` — VẪN CHAT ĐƯỢC, và timer tự resume.** `pending` không chặn `POST /session/:convId`; hành vi chat theo từng trạng thái:

| `talkStatus` | `POST /session/:convId` (gửi message) |
|---|---|
| `notStarted` | ✅ Chat được — message đầu tiên **tự start** timer (luồng cũ, đếm đủ `timeTalkSec`) |
| `running` | ✅ Chat bình thường, timer đang đếm |
| `pending` | ✅ Chat được — message gửi lên **tự resume** timer (đếm tiếp phần còn lại), status chuyển `running`. KHÔNG có chuyện chat "miễn phí" ngoài giờ khi đang pause |
| `expired` | ❌ Chặn — trả SSE `lesson_turn`/`stream_end` với `isFinished: true, reason: "timeout"` ([§7](#7-sse-event-reference)) |

Vì vậy `talk/start` **không bắt buộc** phải gọi trước khi nhắn tiếp — nhưng nên gọi khi quay lại màn hình để lấy `elapsedSec`/`remainingSec` đồng bộ UI đồng hồ đếm.

- **Gọi `talk/end` mỗi khi user rời màn hình talk** (background app, chuyển màn hình). Không gọi thì timer vẫn chạy — thời gian treo app bị tính vào giờ talk và conversation sẽ timeout đúng hạn.
- `talk/start` khi đã `expired` không tạo lại giờ — trả `expired` để FE chuyển sang phase quiz (giống luồng timeout qua SSE `reason: "timeout"`, [§7](#7-sse-event-reference)).

---

### 5.5 Quiz List (for conversation)

After receiving `stream_end` with `isFinished: true`, call this to get the quiz list for the current conversation. Returns only the quizzes the LLM selected (`selectedQuizIds`) — not all quizzes in the lesson. **Tối đa 5 câu** (AI Core chọn ≤ 5 quiz/session); list luôn là **set của lần talk hoàn tất gần nhất** — học lại lesson (vd sau khi regen learning path) thì set mới **thay thế** set cũ, không trộn dồn.

```
GET /api/v1/learning/session/:conversationId/quizzes
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": [
    {
      "id": "quiz.001",
      "type": "MCQ",
      "order": 1,
      "prompt": "Which word means a place people travel to?",
      "payload": {
        "options": ["destination", "navigation", "congestion", "heritage"],
        "correctIndex": 0
      },
      "quizTime": 30
    },
    {
      "id": "quiz.002",
      "type": "READ_ALOUD",
      "order": 2,
      "prompt": null,
      "payload": {
        "options": [],
        "promptDisplay": "I understand. Thank you very much."
      },
      "quizTime": 30
    },
    {
      "id": "quiz.003",
      "type": "SENTENCE_BUILD",
      "order": 3,
      "prompt": null,
      "payload": {
        "wordGiven": ["navigate", "infrastructure", "congestion"],
        "examples": ["Navigate is a key concept in this area."]
      },
      "quizTime": 45
    }
  ]
}
```

> Use `id` (quiz ref) as `quiz_id` when calling quiz-eval.

**Failure cases**

| Condition              | HTTP | errorCode |
| ---------------------- | ---- | --------- |
| Conversation not found | 404  | `ERR24`   |

---

### 5.6 Quiz Detail

Get full data for a single quiz by quiz ref.

```
GET /api/v1/learning/session/:conversationId/quizzes/:quizId
Authorization: Bearer <accessToken>
```

`:quizId` = quiz ref, e.g. `quiz.001`

**Success — HTTP 200**

**MCQ:**

```json
{
  "data": {
    "id": "quiz.001",
    "type": "MCQ",
    "order": 1,
    "prompt": "Which word means a place people travel to?",
    "payload": {
      "options": ["destination", "navigation", "congestion", "heritage"],
      "correctIndex": 0
    },
    "quizTime": 30
  }
}
```

**READ_ALOUD:**

```json
{
  "data": {
    "id": "quiz.002",
    "type": "READ_ALOUD",
    "order": 2,
    "prompt": null,
    "payload": {
      "options": [],
      "promptDisplay": "I understand. Thank you very much."
    },
    "quizTime": 30
  }
}
```

**SENTENCE_BUILD:**

```json
{
  "data": {
    "id": "quiz.003",
    "type": "SENTENCE_BUILD",
    "order": 3,
    "prompt": null,
    "payload": {
      "wordGiven": ["navigate", "infrastructure", "congestion"],
      "examples": [
        "Navigate is a key concept in this area.",
        "Infrastructure is a key concept in this area."
      ]
    },
    "quizTime": 45
  }
}
```

> `quizTime` — calling this endpoint the first time starts the per-quiz timer (seconds). Each quiz has its own independent countdown.

**Failure cases**

| Condition                   | HTTP | errorCode |
| --------------------------- | ---- | --------- |
| Conversation not found      | 404  | `ERR24`   |
| Quiz not found / not active | 404  | `ERR24`   |

---

### 5.7 Quiz Evaluation

Call once per quiz in `selectedQuizIds` as the user answers. Use `questions[].id` (= quiz ref) as `quiz_id`.

```
POST /api/v1/learning/session/:conversationId/quiz-eval
Authorization: Bearer <accessToken>
```

**Request body**

```json
{
  "quizId": "quiz.001",
  "userAnswer": 1
}
```

| Field        | Type             | Required | Description                                   |
| ------------ | ---------------- | -------- | --------------------------------------------- |
| `quizId`     | string           | **Yes**  | Quiz ref (e.g. `"quiz.001"`)                  |
| `userAnswer` | number or string | **Yes**  | Answer value; type depends on quiz type below |

`userAnswer` by quiz type:

| `type`           | `userAnswer` type                  | Example                   |
| ---------------- | ---------------------------------- | ------------------------- |
| `MCQ`            | `number` — 0-based option index    | `1`                       |
| `READ_ALOUD`     | `string` — transcribed/spoken text | `"Nice to meet you"`      |
| `SENTENCE_BUILD` | `string` — assembled sentence      | `"Hello my name is John"` |

**Success — HTTP 200**

**MCQ — correct answer:**

```json
{
  "data": {
    "quizId": "quiz.001",
    "quizType": "MCQ",
    "score": 1.0,
    "feedback": "✅ Correct!",
    "quizCompleted": 1,
    "quizTotal": 3,
    "allQuizCompleted": false
  }
}
```

**MCQ — correct answer but related to a conversation mistake (penalized):**

```json
{
  "data": {
    "quizId": "quiz.001",
    "quizType": "MCQ",
    "score": 0.5,
    "feedback": "✅ Correct, but you made this mistake during the conversation. The quiz tested 'work' vs 'working' which you confused earlier.",
    "quizCompleted": 2,
    "quizTotal": 3,
    "allQuizCompleted": false
  }
}
```

**MCQ — incorrect answer:**

```json
{
  "data": {
    "quizId": "quiz.001",
    "quizType": "MCQ",
    "score": 0.0,
    "feedback": "Incorrect. The correct answer is: Hello",
    "quizCompleted": 3,
    "quizTotal": 3,
    "allQuizCompleted": true
  }
}
```

**READ_ALOUD — good pronunciation:**

```json
{
  "data": {
    "quizId": "quiz.721",
    "quizType": "READ_ALOUD",
    "score": 0.92,
    "feedback": "✅ Good pronunciation!",
    "quizCompleted": 2,
    "quizTotal": 3,
    "allQuizCompleted": false
  }
}
```

**READ_ALOUD — poor pronunciation:**

```json
{
  "data": {
    "quizId": "quiz.721",
    "quizType": "READ_ALOUD",
    "score": 0.45,
    "feedback": "Work on the 'th' sound. You said 'tree' instead of 'three'.",
    "quizCompleted": 2,
    "quizTotal": 3,
    "allQuizCompleted": false
  }
}
```

**READ_ALOUD — invalid audio:**

```json
{
  "data": {
    "quizId": "quiz.721",
    "quizType": "READ_ALOUD",
    "score": 0.0,
    "feedback": "No valid audio provided.",
    "quizCompleted": 2,
    "quizTotal": 3,
    "allQuizCompleted": false
  }
}
```

**SENTENCE_BUILD — all words used, correct grammar (last quiz → `allQuizCompleted: true`):**

```json
{
  "data": {
    "quizId": "quiz.2160",
    "quizType": "SENTENCE_BUILD",
    "score": 1.0,
    "feedback": "Great job! Your sentence is grammatically correct and uses all the given words.",
    "quizCompleted": 3,
    "quizTotal": 3,
    "allQuizCompleted": true
  }
}
```

**SENTENCE_BUILD — grammar error (partial):**

```json
{
  "data": {
    "quizId": "quiz.2160",
    "quizType": "SENTENCE_BUILD",
    "score": 0.5,
    "feedback": "You used all the words but there's a grammar issue: 'Can I has' should be 'Can I have'.",
    "quizCompleted": 3,
    "quizTotal": 3,
    "allQuizCompleted": true
  }
}
```

**SENTENCE_BUILD — missing words:**

```json
{
  "data": {
    "quizId": "quiz.2160",
    "quizType": "SENTENCE_BUILD",
    "score": 0.0,
    "feedback": "You missed the word 'please'. Try to use all the given words.",
    "quizCompleted": 3,
    "quizTotal": 3,
    "allQuizCompleted": true
  }
}
```

**Quiz timer expired (`timeQuiz`) — HTTP 408:**

```json
{
  "statusCode": 408,
  "errorCode": "ERR105",
  "message": "Quiz time expired"
}
```

> When `allQuizCompleted: true` — call `POST /api/v1/learning/session/:convId/score` to finalize the lesson.
>
> BE also marks the conversation as **learned** at this moment. If the app quits/crashes before calling score, the next `GET /lessons/:id` ([§5.3](#53-lesson-detail)) returns `pendingScore: true` + `pendingScoreConversationId` so FE knows to resume scoring.

| Field              | Type           | Description                                       |
| ------------------ | -------------- | ------------------------------------------------- |
| `quizId`           | string         | Quiz ref that was evaluated                       |
| `quizType`         | string         | `MCQ` / `READ_ALOUD` / `SENTENCE_BUILD`           |
| `score`            | `0.0`–`1.0`    | 1.0 = fully correct, 0.0 = wrong, 0.5 = partial   |
| `feedback`         | string \| null | Explanation or correction from AI                 |
| `quizCompleted`    | number         | How many quizzes the user has answered so far     |
| `quizTotal`        | number         | Total quizzes in this lesson                      |
| `allQuizCompleted` | boolean        | `true` when all quizzes are answered — call score |

**Failure cases**

| Condition                                      | HTTP | errorCode |
| ---------------------------------------------- | ---- | --------- |
| Conversation not found                         | 404  | `ERR24`   |
| Quiz ref not found in this lesson              | 404  | `ERR24`   |
| Quiz not started (GET detail not called first) | 400  | `ERR100`  |
| Quiz already answered                          | 409  | `ERR111`  |
| Quiz timer expired (`timeQuiz`)                | 408  | `ERR105`  |

→ On 408: treat as score 0 for this quiz. Continue to the next quiz or call `POST /api/v1/learning/session/:convId/score` directly.

---

### 5.8 Score Lesson

Call **once** after all quiz evaluations are done. No request body.

```
POST /api/v1/session/:conversationId/score
Authorization: Bearer <accessToken>
```

> Works for **both LP and Explore** sessions — determined automatically by `conversationId`.

**Success — HTTP 201**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "lessonScore": {
      "lessonId": "lesson.001",
      "scores": {
        "VScore": 70,
        "PScore": 33.33,
        "MScore": 66.67,
        "LScore": 59.17
      },
      "count": {
        "vocabCompleted": 4,
        "vocabTotal": 5,
        "phraseCompleted": 1,
        "phraseTotal": 3,
        "missionCompleted": 2,
        "missionTotal": 3,
        "topMistakesTotal": 3
      },
      "dims": {
        "D1": { "D1a": 0, "D1b": 0, "D1c": 0, "score": 0 },
        "D2": { "D2a": 0, "D2b": 0, "D2c": 0, "score": 0 },
        "D3": { "D3a": 80, "D3b": 80, "score": 80 },
        "D4": { "D4a": 80, "D4b": 80, "score": 80 },
        "D5": { "D5a": 33, "D5b": 50, "score": 42 },
        "D6": { "D6a": 90, "D6b": 90, "score": 90 }
      },
      "vocabScores": {
        "hello": 1,
        "name": 1,
        "job": 0.5,
        "good": 0,
        "thank": 1
      },
      "phraseScores": {
        "Hello, nice to meet you": 1,
        "I am interested in HR & Recruitment.": 0,
        "Thank you, goodbye..": 0
      },
      "missionScores": {
        "Introduce yourself and describe your previous work experience briefly.": 1,
        "Answer why you are the right person for this job.": 1,
        "Ask the interviewer about the role and team culture.": 0
      },
      "weakestDim": "D1",
      "weakestSubDim": "D1a",
      "summary": [
        "Used polite greetings and professional vocabulary effectively",
        "Said 'I work in the marketing' instead of 'I work in marketing'",
        "Failed to use target phrases 'I am interested in HR & Recruitment' and 'Thank you, goodbye'"
      ],
      "toptip": "Practice using the target phrases 'I am interested in HR & Recruitment' and 'Thank you, goodbye' in your next lesson.",
      "topMistakes": [
        { "wrong": "I work in the marketing", "correct": "I work in marketing" },
        { "wrong": "I work in the business realm", "correct": "I work in the business sector" },
        { "wrong": "I work in the HR", "correct": "I work in HR" }
      ]
    },
    "lesson": {
      "scenarioTitle": "Tech company HR phone screen",
      "contextName": "Work",
      "topicName": "HR & Recruitment",
      "level": "A1"
    },
    "nextLesson": {
      "lessonId": "8fd413f9-f38f-51f9-9c04-12f2966d10d2",
      "scenarioTitle": "Feedback session with junior colleague",
      "contextName": "Work",
      "topicName": "Performance & Feedback",
      "level": "A2"
    }
  },
  "timestamp": "26/05/2026 10:00:15",
  "path": "/api/v1/learning/session/61eea934-0db3-4dcf-98a2-9760dd94d118/score",
  "traceId": "20052465-9e85-4274-96c8-d89b00285d44"
}
```

> `nextLesson` là `null` nếu không có bài tiếp theo (LP: đã hoàn thành tất cả; Explore: đang ở CEFR C2).

**Field reference — `data.lessonScore`**

| Field | Description |
|-------|-------------|
| `scores.LScore` | Tổng điểm 0–100 |
| `scores.VScore` | Điểm vocab 0–100 |
| `scores.PScore` | Điểm phrase 0–100 |
| `scores.MScore` | Điểm mission 0–100 |
| `dims.D1.score` – `dims.D6.score` | Điểm từng dimension (D1=Pronunciation, D2=Fluency, D3=Grammar, D4=Vocabulary, D5=Task, D6=Register) |
| `count.vocabCompleted` / `vocabTotal` | Số vocab đúng / tổng |
| `count.phraseCompleted` / `phraseTotal` | Số phrase đúng / tổng |
| `count.missionCompleted` / `missionTotal` | Số mission hoàn thành / tổng |
| `vocabScores` | Map từng vocab → score (0–1) |
| `phraseScores` | Map từng phrase → score (0–1) |
| `missionScores` | Map từng mission → score (0–1) |
| `weakestDim` | Dimension yếu nhất (D1–D6) |
| `weakestSubDim` | Sub-dimension yếu nhất (D1a, D3b…) |
| `summary` | Mảng nhận xét tổng quan |
| `toptip` | Gợi ý cải thiện chính |
| `topMistakes` | Top lỗi sai (wrong → correct) |

**Field reference — `data`**

| Field | Description |
|-------|-------------|
| `lesson.scenarioTitle` | Tên scenario của bài vừa học |
| `lesson.contextName` | Tên context (Work, Daily Life…) |
| `lesson.topicName` | Tên topic |
| `lesson.level` | CEFR level của bài vừa học (A1–C2) |
| `nextLesson` | Thông tin bài tiếp theo, hoặc `null` |

**Side effects (backend — LP only)**

Chạy trong **một transaction atomic** — chỉ sau khi core chấm điểm thành công:

- `LessonScore` record saved
- Lesson status updated to `COMPLETED`
- Next lesson promoted: `UPCOMING → AVAILABLE`
- Lesson N+3 generation triggered in background

> Nếu core chấm điểm lỗi (sau 3 lần retry nội bộ) → trả **503**, **không có gì
> được lưu**: bài hiện tại vẫn `AVAILABLE`, bài kế vẫn khóa. Mobile cho user
> bấm thử lại (gọi lại `/score`).

**Side effects (backend — Explore only)**

- `ExploreCompletion` upserted — progress % updated tự động
- Conversation soft-deleted
- `LessonScore` **không** lưu DB

**Failure cases**

| Condition                                    | HTTP | errorCode |
| -------------------------------------------- | ---- | --------- |
| Conversation not found                       | 404  | `ERR24`   |
| Conversation has no lesson                   | 400  | `ERR19`   |
| Lesson is LOCKED/UPCOMING                    | 403  | `ERR107`  |
| Lesson already scored (LP only)              | 409  | `ERR111`  |
| Scoring service failed after retries → retry | 503  | `ERR19`   |

---

### 5.10 Lesson Stats

Aggregate counts for the user's current learning path — use for progress bars and level display.

```
GET /api/v1/learning/lesson-stats
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": {
    "totalLessons": 30,
    "completedLessons": 5,
    "availableLessons": 1,
    "lockedLessons": 24,
    "progressPercent": 17,
    "currentLevel": { "code": "A1", "label": "Beginner" }
  }
}
```

| Field              | Description                                                             |
| ------------------ | ----------------------------------------------------------------------- |
| `totalLessons`     | Total lessons in the user's current learning path                       |
| `completedLessons` | Lessons with status `COMPLETED`                                         |
| `availableLessons` | Lessons with status `AVAILABLE` (ready to start)                        |
| `lockedLessons`    | Lessons not yet generated or not yet reachable                          |
| `progressPercent`  | `completedLessons / totalLessons × 100`, rounded                        |
| `currentLevel`     | CEFR level set at onboarding — does not change as lessons are completed |

---

### 5.11 Current Lesson

Returns the lesson the user should resume or start next. Use this for the home screen "Continue" button.

```
GET /api/v1/learning/current-lesson
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": {
    "lesson": {
      "id": "52a0e97f-4a34-5a4a-8313-bc721345308a",
      "lessonRef": "lesson.001",
      "status": "AVAILABLE",
      "unlockedAt": "2026-05-19T06:52:56.218Z",
      "completedAt": null,
      "lastScore": null,
      "missions": [
        {
          "id": "mission.001",
          "title": "Introduce yourself and describe your previous work experience briefly.",
          "intro": "Introduce yourself and your work.",
          "introAudioUrl": "https://static.apero.vn/ai-core-tts/20260519/output/mission_001.mp3",
          "order": 1
        },
        {
          "id": "mission.721",
          "title": "Answer why you are the right person for this job.",
          "intro": null,
          "introAudioUrl": null,
          "order": 2
        }
      ],
      "scenario": {
        "id": "82b1433b-1ba5-5711-9aef-f91ab9d1c136",
        "title": "Tech company HR phone screen",
        "description": "Today you are going to attend a job interview at a local company.",
        "backgroundImg": "https://static.apero.vn/content/uploads/test_15_e4650b8956.png"
      },
      "context": { "id": "uuid", "name": "Work" },
      "topic": { "id": "uuid", "name": "HR & Recruitment" }
    }
  }
}
```

- Returns the `AVAILABLE` lesson when one exists (the active lesson the user is working through).
- Returns the last `COMPLETED` lesson when all lessons are completed and none are `AVAILABLE`.
- Returns `{ "lesson": null }` when onboarding is not yet completed.

The shape of `lesson` matches the items in `GET /api/v1/learning/lessons`.

---

### 5.12 Dashboard

Main home screen data — learning status, quality score chart, learning time, and overall language profile.

> **Path scoping:** `status`, `qualityScore` and `learningTime` are computed **only from the user's current learning path** (`pathVersion`). When the user re-onboards (a new path is generated), these three sections reset — scores and learning time from previous paths are kept in the DB as history but no longer appear here. `overallScore` comes from the AI core service and is **not yet path-scoped** (it aggregates all scored lessons of the user across paths until the AI core supports path/source separation).

```
GET /api/v1/learning/dashboard?days=7&period=week
Authorization: Bearer <accessToken>
```

| Query param | Type              | Default | Description                                 |
| ----------- | ----------------- | ------- | ------------------------------------------- |
| `days`      | int               | `7`     | Number of days for the quality score chart  |
| `period`    | `week` \| `month` | `week`  | Grouping period for the learning time chart |

**Success — HTTP 200**

```json
{
  "data": {
    "status": "Active",
    "qualityScore": [
      { "date": "2026-05-13", "avgScore": null },
      { "date": "2026-05-14", "avgScore": 78 },
      { "date": "2026-05-15", "avgScore": 82 },
      { "date": "2026-05-16", "avgScore": null },
      { "date": "2026-05-17", "avgScore": 75 },
      { "date": "2026-05-18", "avgScore": 80 },
      { "date": "2026-05-19", "avgScore": 85 }
    ],
    "learningTime": {
      "period": "week",
      "entries": [
        { "label": "Mon", "date": "2026-05-13", "durationMinutes": 0 },
        { "label": "Tue", "date": "2026-05-14", "durationMinutes": 22 },
        { "label": "Wed", "date": "2026-05-15", "durationMinutes": 18 },
        { "label": "Thu", "date": "2026-05-16", "durationMinutes": 0 },
        { "label": "Fri", "date": "2026-05-17", "durationMinutes": 25 },
        { "label": "Sat", "date": "2026-05-18", "durationMinutes": 30 },
        { "label": "Sun", "date": "2026-05-19", "durationMinutes": 15 }
      ],
      "totalMinutes": 110,
      "avgMinutes": 22
    },
    "overallScore": {
      "LScore": 76,
      "dims": {
        "D1": 68,
        "D2": 79,
        "D3": 81,
        "D4": 76,
        "D5": 83,
        "D6": 78
      },
      "weakestDim": "D1",
      "strongestDim": "D5",
      "trend": {
        "D1": "+0.00",
        "D2": "+1.50",
        "D3": "+2.00",
        "D4": "+0.00",
        "D5": "+3.00",
        "D6": "+0.00"
      },
      "lastOverallFeedback": "Good progress overall. Focus on pronunciation to move to the next level.",
      "lastUpdatedAt": "2026-05-19T10:00:00.000Z",
      "batchCount": 3,
      "totalLessons": 9
    }
  }
}
```

**`status` values**

| Value      | Meaning                                                               |
| ---------- | --------------------------------------------------------------------- |
| `Starter`  | No completed lessons yet                                              |
| `Active`   | On pace — completed enough lessons this week relative to `lwRequired` |
| `Behind`   | Not on pace this week, but last lesson was within 10 days             |
| `Off pace` | Last completed lesson was more than 10 days ago                       |

**`qualityScore` array** — one entry per day in the `days` window (oldest → newest)

| Field      | Description                                                                             |
| ---------- | --------------------------------------------------------------------------------------- |
| `date`     | `YYYY-MM-DD` (UTC)                                                                      |
| `avgScore` | Average `overallScore` 0–100 for lessons completed on that day, or `null` if no lessons |

**`learningTime` object**

| Field          | Description                                                                                                                                                                     |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `period`       | `week` or `month`                                                                                                                                                               |
| `entries`      | For `week`: 7 entries Mon–today, each with `label` (e.g. `"Mon"`) and `date`. For `month`: grouped by calendar week, each with `label` (`"Week 1"` etc), `startDate`, `endDate` |
| `totalMinutes` | Sum of all `durationMinutes` in the period                                                                                                                                      |
| `avgMinutes`   | `totalMinutes / activeDays` (days with at least one lesson), or `null` if none                                                                                                  |

`durationMinutes` per entry = **activity-anchored duration** of each lesson session, summed for all lessons scored in that day/week:

- A session starts at the user's **first message** in the conversation (the bot greeting and any idle time before the user actually starts talking are excluded — a lesson opened and abandoned counts as 0).
- Session activity events = all conversation messages + quiz opens (`QuizAnswer.startedAt`, captured when `GET /session/:convId/quizzes/:quizId` starts the quiz timer) + quiz answers + the scoring moment.
- Duration = sum of the gaps between consecutive events, with **each gap capped at 5 minutes**. Long idle pauses at any point (mid-chat, between chat and quiz, between quiz and scoring — e.g. the app left open overnight) therefore add at most 5 minutes each instead of hours.

**`overallScore` object** — `null` when no AI profile exists yet

| Field                 | Description                                                                                                |
| --------------------- | ---------------------------------------------------------------------------------------------------------- |
| `LScore`              | Overall language score 0–100                                                                               |
| `dims.D1`–`dims.D6`   | Per-dimension scores 0–100 (D1=Pronunciation, D2=Fluency, D3=Grammar, D4=Vocabulary, D5=Task, D6=Register) |
| `weakestDim`          | Key of the lowest-scoring dimension (e.g. `"D1"`)                                                          |
| `strongestDim`        | Key of the highest-scoring dimension                                                                       |
| `trend`               | Per-dimension score delta string (e.g. `"+1.50"`, `"-0.50"`, `"+0.00"`)                                    |
| `lastOverallFeedback` | AI-generated feedback summary                                                                              |
| `lastUpdatedAt`       | ISO 8601 timestamp of last overall score computation                                                       |
| `batchCount`          | Number of scoring batches included                                                                         |
| `totalLessons`        | Total lessons factored into this score                                                                     |

> `overallScore` is computed by the AI engine. It is updated when `POST /api/v1/learning/session/overall` is called (every 3 completed lessons). Between updates the cached value is returned — it does not change lesson-by-lesson.

**Failure cases**

| Condition         | HTTP | errorCode |
| ----------------- | ---- | --------- |
| Not authenticated | 401  | `ERR15`   |

---

### 5.13 Lesson Score History

```
GET /api/v1/learning/lessons/:lessonId/scores
Authorization: Bearer <accessToken>
```

**Success — HTTP 200** — newest first

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": [
    {
      "id": "1754cf6e-1234-4787-aa1f-38a9852ebf53",
      "createdAt": "2026-05-20T08:34:09.175Z",
      "d1Pronunciation": 0,
      "d2Fluency": 100,
      "d3Grammar": 100,
      "d4Vocabulary": 100,
      "d5Task": 84,
      "d6Register": 100,
      "overallScore": 38,
      "topTip": "Remember to ask questions to show engagement and gather information.",
      "summary": [
        "Introduced yourself clearly and professionally",
        "Did not ask a question about HR & Recruitment",
        "Did not use target phrases"
      ],
      "wordCorrect": 1,
      "wordTotal": 5,
      "phraseCorrect": 0,
      "phraseTotal": 3,
      "missionCompleted": 2,
      "missionTotal": 3
    }
  ]
}
```

> **pathVersion filtering**: This endpoint only returns scores from the user's **current learning path version**. Scores from previous path versions (before re-onboarding) are excluded. If the user re-onboarded and has not yet completed this lesson in the new path, `data` will be `[]`. This is expected behavior — the user must re-complete the lesson to generate a score for the new path.

**Failure cases**

| Condition                                         | HTTP | errorCode |
| ------------------------------------------------- | ---- | --------- |
| `lessonId` not found for current path version     | 404  | `ERR24`   |

---

### 5.14 List Messages

Get paginated message history for a conversation. Use this to display chat transcript after a session ends.

```
GET /api/v1/conversations/:conversationId/messages?page=1&limit=20
Authorization: Bearer <accessToken>
```

| Query param | Type | Default | Description              |
| ----------- | ---- | ------- | ------------------------ |
| `page`      | int  | `1`     | Page number (1-based)    |
| `limit`     | int  | `20`    | Items per page (max 100) |

**Success — HTTP 200**

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "items": [
      {
        "id": "a1b2c3d4-0001-0001-0001-000000000001",
        "role": "user",
        "content": "Hello, nice to meet you.",
        "audioUrl": "uploads/recording_001.mp3",
        "createdAt": "2026-05-20T08:01:00.000Z",
        "providerMessageId": "msg_abc123"
      },
      {
        "id": "a1b2c3d4-0001-0001-0001-000000000002",
        "role": "assistant",
        "content": "Nice to meet you too! Could you tell me a bit about your background?",
        "audioUrl": "https://static.apero.vn/ai-core-tts/20260520/output/abc123_0.mp3",
        "createdAt": "2026-05-20T08:01:05.000Z",
        "providerMessageId": "msg_def456"
      }
    ],
    "total": 12,
    "page": 1,
    "limit": 20
  }
}
```

**Field reference**

| Field               | Description                                                                                              |
| ------------------- | -------------------------------------------------------------------------------------------------------- |
| `role`              | `"user"` or `"assistant"`                                                                                |
| `content`           | Text content of the message                                                                              |
| `audioUrl`          | User messages: S3 key from presigned upload. Assistant messages: full TTS HTTPS URL. **Field is omitted (not present) when no audio was recorded or generated.** |
| `providerMessageId` | Internal AI provider message ID — not needed by mobile                                                   |

**Failure cases**

| Condition              | HTTP | errorCode |
| ---------------------- | ---- | --------- |
| Conversation not found | 404  | `ERR24`   |
| Not authenticated      | 401  | `ERR15`   |

---

## 6. Upload (Presigned URL)

Get a presigned S3 URL to upload a file directly from the device — no auth required.

```
GET /api/v1/upload/presigned-url?fileName=profile-image.jpg&contentType=image%2Fjpeg&expiresIn=3600
```

| Query param   | Required | Example                        | Notes                                            |
| ------------- | -------- | ------------------------------ | ------------------------------------------------ |
| `fileName`    | No       | `audio.mp3`                    | If omitted, BE generates a UUID-based filename   |
| `contentType` | No       | `audio/mpeg`                   | If omitted, BE uses a default content type       |
| `expiresIn`   | No       | `3600` (seconds, default 3600) |                                                  |

> **Recommendation:** Always send `fileName` and `contentType` for correct S3 metadata and CDN caching.

**Success — HTTP 201**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "url": "https://cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com/iip505/20260525/<traceId>/<uuid>.jpg?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Signature=...&x-id=PutObject",
    "path": "iip505/20260525/<traceId>/<uuid>.jpg"
  },
  "timestamp": "25/05/2026 02:38:59",
  "path": "/api/v1/upload/presigned-url?fileName=profile-image.jpg&contentType=image%2Fjpeg&expiresIn=3600",
  "traceId": "uuid-correlation-id"
}
```

| Field  | Description |
| ------ | ----------- |
| `url`  | Presigned S3 PUT URL — upload directly to this URL |
| `path` | S3 key to use when referencing the file (e.g. as `audioUrl` in session turns) |

**Upload flow**

```
1. GET /api/v1/upload/presigned-url?fileName=recording.mp3&contentType=audio%2Fmpeg
   → receive { url, path }

2. PUT <url>
   Content-Type: audio/mpeg
   Body: <raw binary audio data>
   → HTTP 200 (direct S3 response, no backend involved)

3. Use <path> as audioUrl when sending session turns:
   POST /api/v1/learning/session/:convId
   { "message": "Hello", "audioUrl": "iip505/20260525/.../recording.mp3" }
```

**Failure cases**

| Condition             | HTTP | errorCode |
| --------------------- | ---- | --------- |
| `fileName` missing    | 400  | `ERR16`   |
| `contentType` missing | 400  | `ERR16`   |

---

## 7. SSE Event Reference

Full event type list for `/api/v1/learning/session/:conversationId`:

| Event type     | Trigger                | Fatal?                 |
| -------------- | ---------------------- | ---------------------- |
| `stream_chunk` | AI text token arriving | No                     |
| `lesson_turn`  | AI turn fully complete | No                     |
| `tts_ready`    | TTS audio synthesized  | No                     |
| `tts_error`    | TTS synthesis failed   | No — fall back to text |
| `tts_timeout`  | TTS request timed out  | No — fall back to text |
| `stream_end`   | Turn fully done        | No                     |
| `error`        | Fatal stream error     | **Yes** — close stream |

---

### Full field matrix

Every field across all event types — `—` means the field is absent for that event.

| Field                      | `stream_chunk`   | `lesson_turn`    | `tts_ready`             | `tts_error`    | `tts_timeout`   | `stream_end`                    | `error`   |
| -------------------------- | ---------------- | ---------------- | ----------------------- | -------------- | --------------- | ------------------------------- | --------- |
| `type`                     | `"stream_chunk"` | `"lesson_turn"`  | `"tts_ready"`           | `"tts_error"`  | `"tts_timeout"` | `"stream_end"`                  | `"error"` |
| `stepIndex`                | int              | int              | int                     | int            | int             | int                             | int       |
| `operationId`              | string           | string           | string                  | string         | string          | string                          | string    |
| `timestamp`                | unix ms          | unix ms          | unix ms                 | unix ms        | unix ms         | unix ms                         | unix ms   |
| `data.chunkType`           | `"text"`         | —                | —                       | —              | —               | —                               | —         |
| `data.content`             | string           | —                | —                       | —              | —               | —                               | —         |
| `data.botText`             | —                | string           | —                       | —              | —               | —                               | —         |
| `data.situation`           | —                | string \| null   | —                       | —              | —               | —                               | —         |
| `data.npcLines`            | —                | object[]         | —                       | —              | —               | —                               | —         |
| `data.correction`          | —                | string \| null   | —                       | —              | —               | —                               | —         |
| `data.hint`                | —                | string \| null   | —                       | —              | —               | —                               | —         |
| `data.displayMissions`     | —                | string[]         | —                       | —              | —               | —                               | —         |
| `data.flags.isFinished`    | —                | boolean          | —                       | —              | —               | —                               | —         |
| `data.flags.missionMoment` | —                | boolean          | —                       | —              | —               | —                               | —         |
| `data.flags.missionMomentTitle` | —           | string \| null   | —                       | —              | —               | —                               | —         |
| `data.flags.justCompleted` | —                | string[]         | —                       | —              | —               | —                               | —         |
| `data.progress.completed`  | —                | int              | —                       | —              | —               | —                               | —         |
| `data.progress.total`      | —                | int              | —                       | —              | —               | —                               | —         |
| `data.selectedQuizIds`     | —                | string[]         | —                       | —              | —               | string[]                        | —         |
| `data.phase`               | —                | `"lesson"`       | —                       | —              | —               | —                               | —         |
| `data.audioUrl`            | —                | —                | string (full HTTPS URL) | —              | —               | string \| null (full HTTPS URL) | —         |
| `data.code`                | —                | —                | —                       | `"TTS_FAILED"` | `"TIMEOUT"`     | —                               | —         |
| `data.reason`              | —                | `"timeout"` \| — | —                       | string         | string          | `"timeout"` \| —                | —         |
| `data.retryable`           | —                | —                | —                       | `true`         | `true`          | —                               | —         |
| `data.text`                | —                | —                | —                       | —              | —               | string \| null                  | —         |
| `data.isFinished`          | —                | —                | —                       | —              | —               | boolean                         | —         |
| `data.message`             | —                | —                | —                       | —              | —               | —                               | string    |

> **`audioUrl`** in `tts_ready` and `stream_end` is a full HTTPS URL — use it directly.
>
> **`tts_error` / `tts_timeout`** are non-fatal. Always fall back to `lesson_turn.botText` — never block UI waiting for audio.
>
> **`stream_end.selectedQuizIds`** is populated only when `isFinished: true`. Otherwise it is `[]`.

---

## 8. Enum Reference

### `LessonStatus`

Used in `GET /api/v1/learning/lessons` and `GET /api/v1/learning/current-lesson`.

| Value       | Meaning                                                    |
| ----------- | ---------------------------------------------------------- |
| `AVAILABLE` | Ready to study — the user can start this lesson now        |
| `UPCOMING`  | Next in queue — content pre-loaded but not yet playable    |
| `LOCKED`    | Content not yet generated — will unlock as user progresses |
| `COMPLETED` | Finished at least once — may be replayed                   |

### `QuizType`

Used in `GET /api/v1/learning/lessons/:id` (`questions[].type`) and `POST /api/v1/learning/session/:convId/quiz-eval` (`quizType` in response).

| Value            | `userAnswer` type               | Description                                        |
| ---------------- | ------------------------------- | -------------------------------------------------- |
| `MCQ`            | `number` — 0-based option index | Multiple choice; `correctIndex` not sent to client |
| `READ_ALOUD`     | `string` — spoken/transcribed   | User reads a sentence aloud                        |
| `SENTENCE_BUILD` | `string` — assembled sentence   | User arranges words into a sentence                |

### `LearningStatus`

Used in `GET /api/v1/learning/dashboard` (`status` field).

| Value      | Condition                                                    |
| ---------- | ------------------------------------------------------------ |
| `Starter`  | No lessons completed yet                                     |
| `Off pace` | Last completed lesson was ≥ 10 days ago                      |
| `Active`   | Completed enough lessons this week relative to weekly target |
| `Behind`   | Not on pace this week, but last lesson within 10 days        |

> Status is evaluated in the order listed above — `Starter` takes priority over `Off pace`, etc.

---

## 9. API Signature

### 9.1 Overview

Every request must include three signature headers that prove the request comes from a trusted client with a valid API key. The mechanism uses **RSA asymmetric encryption**: the server holds a private key to decrypt; the client uses the matching public key to encrypt.

**Current enforcement status**: Signature headers are **optional** — a missing or invalid signature logs a warning on the server but does not block the request. Once the server sets `SIGNATURE_REQUIRED=true`, all requests without a valid signature will receive `401 ERR08`. Include all three headers in every request now to be forward-compatible.

---

### 9.2 How It Works

```
Client                                     Server
  │                                           │
  │  1. timestamp = Date.now()                │
  │  2. payload   = "{timestamp}@@@{apiKey}"  │
  │  3. signature = RSA_encrypt(payload,      │
  │                   publicKey, PKCS1)       │
  │  4. sig_b64   = base64(signature)        │
  │                                           │
  │──── POST /api/v1/... ──────────────────►  │
  │     x-api-timestamp: {timestamp}          │  1. Extract x-api-timestamp + x-api-signature
  │     x-api-signature: {sig_b64}            │  2. RSA_decrypt(sig_b64, privateKey)
  │     x-api-bundleid:  {bundleId}           │  3. Parse "{timestamp}@@@{apiKey}"
  │                                           │  4. Verify decrypted_timestamp == x-api-timestamp
  │                                           │  5. Verify |now - timestamp| < 300 000 ms
  │                                           │  6. Verify apiKey via key service
  │◄────────────────────────────────────────  │
```

**Credentials you receive from Apero:**
| Credential | Description |
|------------|-------------|
| `apiKey` | String identifier embedded in every signature payload |
| `publicKey` | RSA public key (PEM format) used to encrypt the payload |
| `bundleId` | Your app's bundle ID sent as `x-api-bundleid` |

**Issued credentials for this app — môi trường DEV:**

> ⚠️ Các giá trị dưới đây chỉ dùng cho **môi trường DEV** (`https://api-chatbot-ai-iip505.dev.aperogroup.ai/`). Credentials cho production xem [§14 Production Environment](#14-production-environment).

| Credential | Value |
|------------|-------|
| `bundleId` | `com.ailanguagespeaking.aiconversation.practicespeaking` |
| `apiKey`   | `sk-ld4YBhy4dqjja9sgHMbbshbKKZ5W9VmHdP5gtxzVvSYtgW6VOY` |

`publicKey` (PEM):

```
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAo5mbR6L4hQKZmAGh6fEK
GvE5fBgdm6rU8WxwbMWOHk/u/wAYxnP9bEzY5N8/L9tX9kyPH9sI+UYZsL2v3lZw
9eMF77jiAxbr/HmHdg0OmmpB1yvJ9dsGbYOBjR8Rtjpf1P5MVKleRJTePEwlE6C/
KkGwzjtY15x9KD2wqkKZEDMoseT0leqy9/BokmPuylr8RGW3c/NUMiHdzRcPqzIx
TC1REcfTStQHFG4Tk8OInV4LrBKC+PM5M8+qi7MJf6MrF8bARSRA1wYwicl75Slw
Wl7me/63Z6p371zk07sQDO9FF2w13vOZDmxG5uOrWUMYP1Pm6QswBfYd6taiZRkQ
qwIDAQAB
-----END PUBLIC KEY-----
```

---

### 9.3 Step-by-Step: Generating a Signature

1. **Capture the timestamp** — call `Date.now()` (or platform equivalent) to get the current Unix timestamp in **milliseconds**. Do this immediately before building the request — never cache a timestamp across requests.

2. **Build the payload string** — two accepted formats:

   | Format     | Payload                            | Use when                             |
   | ---------- | ---------------------------------- | ------------------------------------ |
   | Basic      | `{timestamp}@@@{apiKey}`           | Minimum viable signature             |
   | With nonce | `{timestamp}@@@{apiKey}@@@{nonce}` | Recommended — adds replay protection |

   Examples:

   ```
   Basic:      "1716000000000@@@sk-myapikey123"
   With nonce: "1716000000000@@@sk-myapikey123@@@x7f2qk9m3pz"
   ```

   The nonce is any random alphanumeric string unique per request (e.g. 15–30 chars). The server accepts both formats — the nonce field is optional on the server side.

3. **Encrypt with RSA PKCS1**:
   - Algorithm: `RSA/ECB/PKCS1Padding`
   - Input: UTF-8 bytes of the payload string
   - Key: RSA public key (PEM format, provided by Apero)

4. **Base64-encode the encrypted bytes** — standard Base64, no line breaks.

5. **Set request headers**:
   ```
   x-api-signature:  <base64-encoded encrypted payload>
   x-api-timestamp:  <same timestamp used in step 1>
   x-api-bundleid:   <your app bundle ID>
   App-name:         <your app name>     (optional)
   ```

> **Critical**: The `x-api-timestamp` header value must be the **exact same integer** embedded inside the encrypted payload. The server decrypts the signature, extracts the timestamp from the payload, and compares it byte-for-byte against the header.

---

### 9.4 Timestamp Rules

| Rule       | Detail                                                                              |
| ---------- | ----------------------------------------------------------------------------------- |
| Unit       | Unix **milliseconds** (13-digit integer) — not seconds                              |
| Match      | `x-api-timestamp` must equal the timestamp inside the encrypted payload             |
| Expiry     | Request is rejected if `\|server_time − timestamp\| ≥ 300 000 ms` (5 minutes)       |
| Clock skew | Keep device clock in sync (NTP). A clock more than 5 minutes off will cause `ERR05` |

---

### 9.5 Server Timestamp Endpoint (Clock Sync)

If the device clock may be out of sync, call this endpoint first to get the authoritative server time before building the signature. This endpoint requires **no** signature headers.

```
GET /api/timestamp
```

No authentication required. No request body.

**Success — HTTP 200**

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "timestamp": 1716000000000,
    "timestampIso": "2026-05-18T10:00:00.000Z"
  },
  "timestamp": "18/05/2026 10:00:00",
  "path": "/api/timestamp",
  "traceId": "uuid"
}
```

| Field               | Type     | Description                                     |
| ------------------- | -------- | ----------------------------------------------- |
| `data.timestamp`    | `number` | Current server UTC time — Unix **milliseconds** |
| `data.timestampIso` | `string` | Current server UTC time — ISO 8601              |

**When to call:**

- On app cold-start, before the first signed request
- After receiving `ERR05` (signature expired) — indicates the device clock has drifted beyond the 5-minute window

**Usage pattern:**

```
GET /api/timestamp          ← no signature needed
← { data: { timestamp: 1716000000000, ... } }

Use data.timestamp as the value for:
  • x-api-timestamp header
  • the timestamp embedded inside the signature payload
```

---

### 9.6 Implementation Examples

**JavaScript / Node.js**

```js
const crypto = require('crypto');

const PUBLIC_KEY = `-----BEGIN PUBLIC KEY-----
<paste RSA public key from Apero here>
-----END PUBLIC KEY-----`;

function generateSignature(apiKey, bundleId, appName) {
  const timestamp = Date.now();

  // Optional: add a nonce for replay protection
  const nonce =
    Math.random().toString(36).substring(2, 15) +
    Math.random().toString(36).substring(2, 15);

  const payload = `${timestamp}@@@${apiKey}@@@${nonce}`;

  const encrypted = crypto.publicEncrypt(
    {
      key: PUBLIC_KEY,
      passphrase: '',
      padding: crypto.constants.RSA_PKCS1_PADDING,
      oaepHash: 'sha256',
    },
    Buffer.from(payload),
  );

  return {
    'x-api-signature': encrypted.toString('base64'),
    'x-api-timestamp': timestamp,
    'x-api-bundleid': bundleId,
    'App-name': appName,
  };
}

// Usage — attach to any request
const headers = generateSignature('sk-myapikey123', 'com.example.app', 'MyApp');
```

---

**iOS — Swift**

```swift
import Foundation
import Security

/// Returns a base64-encoded RSA-PKCS1 signature, or nil on failure.
func makeSignature(apiKey: String, publicKey: SecKey, timestamp: Int64) -> String? {
    let payload = "\(timestamp)@@@\(apiKey)"
    guard let data = payload.data(using: .utf8) else { return nil }
    var error: Unmanaged<CFError>?
    guard let encrypted = SecKeyCreateEncryptedData(
        publicKey,
        .rsaEncryptionPKCS1,
        data as CFData,
        &error
    ) else { return nil }
    return (encrypted as Data).base64EncodedString()
}

// Usage
let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
var request = URLRequest(url: url)
request.setValue(String(timestamp),           forHTTPHeaderField: "x-api-timestamp")
request.setValue(bundleId,                    forHTTPHeaderField: "x-api-bundleid")
request.setValue(
    makeSignature(apiKey: apiKey, publicKey: rsaPublicKey, timestamp: timestamp),
    forHTTPHeaderField: "x-api-signature"
)
```

**Android — Kotlin**

```kotlin
import android.util.Base64
import java.security.KeyFactory
import java.security.spec.X509EncodedKeySpec
import javax.crypto.Cipher

/** Returns a base64-encoded RSA-PKCS1 signature. */
fun makeSignature(apiKey: String, publicKeyPem: String, timestamp: Long): String {
    val stripped = publicKeyPem
        .replace("-----BEGIN PUBLIC KEY-----", "")
        .replace("-----END PUBLIC KEY-----", "")
        .replace("\n", "")
    val keyBytes = Base64.decode(stripped, Base64.DEFAULT)
    val publicKey = KeyFactory.getInstance("RSA")
        .generatePublic(X509EncodedKeySpec(keyBytes))

    val cipher = Cipher.getInstance("RSA/ECB/PKCS1Padding")
    cipher.init(Cipher.ENCRYPT_MODE, publicKey)

    val payload = "${timestamp}@@@${apiKey}"
    val encrypted = cipher.doFinal(payload.toByteArray(Charsets.UTF_8))
    return Base64.encodeToString(encrypted, Base64.NO_WRAP)
}

// Usage
val timestamp = System.currentTimeMillis()
request.addHeader("x-api-timestamp", timestamp.toString())
request.addHeader("x-api-bundleid",  bundleId)
request.addHeader("x-api-signature", makeSignature(apiKey, publicKeyPem, timestamp))
```

---

### 9.7 Signature Error Codes

| errorCode | HTTP | Message                            | Cause                                          | Fix                                                  |
| --------- | ---- | ---------------------------------- | ---------------------------------------------- | ---------------------------------------------------- |
| `ERR01`   | 400  | Invalid scheme payload             | Decrypted payload doesn't match `{ts}@@@{key}` | Check the `@@@` separator — do not URL-encode it     |
| `ERR02`   | 400  | Invalid keyId                      | API key inside the signature is not recognised | Confirm `apiKey` value matches what Apero issued     |
| `ERR03`   | 400  | Invalid timestamp                  | `x-api-timestamp` ≠ timestamp inside signature | Use the same variable for both header and payload    |
| `ERR04`   | 400  | Invalid format timestamp           | Timestamp cannot be parsed as a number         | Send an integer (ms), not an ISO date string         |
| `ERR05`   | 400  | Signature has expired              | Request is > 5 minutes old                     | Generate a fresh timestamp per request — never reuse |
| `ERR06`   | 400  | Error decrypted signature          | Private key could not decrypt the signature    | Verify you used the correct RSA public key           |
| `ERR07`   | 503  | Connection fail to api key service | Key verification service unreachable           | Retry with exponential backoff                       |
| `ERR08`   | 400  | Require header                     | `x-api-signature` or `x-api-timestamp` missing | Include all three signature headers on every request |
| `ERR09`   | 400  | Missing signature params           | Header present but empty                       | Ensure header values are non-empty strings           |

---

## 10. User Profile — `GET /api/v1/auth/me`

```
GET /api/v1/auth/me
Authorization: Bearer <accessToken>
```

Returns the full user profile including learning path and weekly progress stats needed for the **Target** widget.

### 10.1 Response Example

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
    "deviceId": "device-001",
    "email": null,
    "displayName": "Alex",
    "avatar": null,
    "nativeLocale": "vi",
    "timezone": null,
    "lwRequired": 22,
    "targetLanguageId": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
    "currentLevelId": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
    "onboardingCompletedAt": "2026-05-22T04:39:04.566Z",
    "weeklyLessonsCompleted": 2,
    "onboardingData": {
      "age": 28,
      "accent": "british",
      "topics": ["technology", "daily conversation", "startup"],
      "persona": "motivational",
      "user_name": "Alex",
      "l1_language": "vi",
      "target_cefr": "C1",
      "current_cefr": "A2",
      "resolvedCefr": "A2",
      "deadline_weeks": 16,
      "feedback_style": "constructive",
      "targetLanguage": "en",
      "specific_target": "I want to improve my English for job interviews and remote meetings",
      "lessons_per_week": 12,
      "study_days_per_week": 6
    },
    "metadata": null,
    "learningPath": {
      "pace": "aggressive",
      "target": "Improve English for job interviews and remote meetings",
      "lwRequired": 22,
      "totalLessonsToTarget": 30,
      "totalLessonsJourney": 350,
      "lessonsPerDay": 4,
      "selectedContexts": ["Work", "Social Media"],
      "levelDistribution": { "A2": 2, "B1": 8, "B2": 10, "C1": 10 },
      "user": {
        "name": "Alex",
        "goal": "I want to improve my English for job interviews and remote meetings",
        "l1Language": "vi",
        "lwRequired": 22,
        "targetCefr": "C1",
        "currentCefr": "A2",
        "deadlineWeeks": 16,
        "targetLanguage": "en",
        "studyDaysPerWeek": 6
      },
      "lessons": [
        { "level": "A2", "order": 1,  "phase": "Warm-up", "topic": "HR & Recruitment",          "context": "Work",         "lessonId": "fc83bce4-ea54-5cb9-abbe-10970619aad5", "lessonRef": "lesson.002", "scenarioTitle": "Tech company HR phone screen",                  "backgroundScenario": "https://static.apero.vn/content/uploads/test_15_e4650b8956.png" },
        { "level": "A2", "order": 2,  "phase": "Warm-up", "topic": "Meetings & Presentations",  "context": "Work",         "lessonId": "a6f09c6b-4785-501c-b7ba-79e277b0ecf1", "lessonRef": "lesson.020", "scenarioTitle": "Leading weekly team stand-up",                  "backgroundScenario": "https://static.apero.vn/content/uploads/Open_plan_office_stand_up_area_202605141627_4_5ccdb51b7d_jpg_202605151549_1543858601.jpeg" },
        { "level": "B1", "order": 3,  "phase": "Bridge",  "topic": "Remote Work & Teamwork",    "context": "Work",         "lessonId": "1e721a3f-8cfc-591a-9b0d-7e5df0b82db6", "lessonRef": "lesson.075", "scenarioTitle": "Remote onboarding via video call",              "backgroundScenario": "https://static.apero.vn/content/uploads/Home_video_call_setup_desk_202605151637_4077c1b610.jpeg" },
        { "level": "B1", "order": 4,  "phase": "Bridge",  "topic": "HR & Recruitment",          "context": "Work",         "lessonId": "33ec6a64-6c44-5111-b40c-cce7a4473297", "lessonRef": "lesson.009", "scenarioTitle": "Following up after job interview",              "backgroundScenario": "https://static.apero.vn/content/uploads/Tidy_desk_with_laptop_notebook_202605150908_44cf13caa9.jpeg" },
        { "level": "B1", "order": 5,  "phase": "Bridge",  "topic": "Performance & Feedback",    "context": "Work",         "lessonId": "9ff35d04-f74a-5ac8-be56-d20460239425", "lessonRef": "lesson.063", "scenarioTitle": "Responding to performance review",              "backgroundScenario": "https://static.apero.vn/content/uploads/Executive_office_with_desk_and_202605151624_f7dac3762c.jpeg" },
        { "level": "B1", "order": 6,  "phase": "Bridge",  "topic": "Meetings & Presentations",  "context": "Work",         "lessonId": "4ace1c70-8b65-54f4-a7f1-c1c309157c42", "lessonRef": "lesson.033", "scenarioTitle": "Presenting project update to team",             "backgroundScenario": "https://static.apero.vn/content/uploads/Team_meeting_room_with_table_202605141707_a6816a20d1.jpeg" },
        { "level": "B1", "order": 7,  "phase": "Bridge",  "topic": "Emails & Communication",    "context": "Work",         "lessonId": "56570263-f376-54cf-8058-8441aae2bd53", "lessonRef": "lesson.039", "scenarioTitle": "Apologising for missed deadline",               "backgroundScenario": "https://static.apero.vn/content/uploads/A_modern_office_workspace_soft_202605141723_ab87c5eff8.jpeg" },
        { "level": "B1", "order": 8,  "phase": "Bridge",  "topic": "Remote Work & Teamwork",    "context": "Work",         "lessonId": "558737b1-0135-5a32-aeff-d5e3c57a47c9", "lessonRef": "lesson.087", "scenarioTitle": "Requesting better remote work tools",           "backgroundScenario": "https://static.apero.vn/content/uploads/Home_video_call_setup_desk_202605151637_6ac1080ab9.jpeg" },
        { "level": "B1", "order": 9,  "phase": "Bridge",  "topic": "HR & Recruitment",          "context": "Work",         "lessonId": "9b2094fb-6380-55e5-829d-4a61090518e4", "lessonRef": "lesson.015", "scenarioTitle": "Salary negotiation with HR",                    "backgroundScenario": "https://static.apero.vn/content/uploads/Corporate_meeting_room_with_table_202605141626_3_2dc11722e8.jpeg" },
        { "level": "B1", "order": 10, "phase": "Bridge",  "topic": "Performance & Feedback",    "context": "Work",         "lessonId": "b79f378e-a158-5124-9347-2e63b420022a", "lessonRef": "lesson.069", "scenarioTitle": "Promotion discussion with manager",             "backgroundScenario": "https://static.apero.vn/content/uploads/Executive_office_with_desk_and_202605151624_7841c9dcb9.jpeg" },
        { "level": "B2", "order": 11, "phase": "Core",    "topic": "Creating Content",           "context": "Social Media", "lessonId": "3b8cd9d6-d52d-5e86-a56e-0896ce2e03f5", "lessonRef": "lesson.634", "scenarioTitle": "Planning short social media video",             "backgroundScenario": "https://static.apero.vn/content/uploads/Content_creator_home_studio_back_202605161738_d2b115bd0b.jpeg" },
        { "level": "B2", "order": 12, "phase": "Core",    "topic": "Engaging with Posts",        "context": "Social Media", "lessonId": "13cb564f-3f07-5d7b-a72a-68dfa3d86c49", "lessonRef": "lesson.652", "scenarioTitle": "Leaving thoughtful comment on post",            "backgroundScenario": "https://static.apero.vn/content/uploads/Home_desk_lounge_pastel_render_202605161742_2806f9d203.jpeg" },
        { "level": "B2", "order": 13, "phase": "Core",    "topic": "Emails & Communication",    "context": "Work",         "lessonId": "2e9fdcaf-a1a3-5ec9-bb4d-5ea09cff1d99", "lessonRef": "lesson.046", "scenarioTitle": "Responding to customer complaint",              "backgroundScenario": "https://static.apero.vn/content/uploads/Office_workspace_desk_monitor_ke_202605141730_3_f820485a3c.jpeg" },
        { "level": "B2", "order": 14, "phase": "Core",    "topic": "Remote Work & Teamwork",    "context": "Work",         "lessonId": "8d3e8d42-c250-5803-a495-1e4fa82e9d09", "lessonRef": "lesson.082", "scenarioTitle": "Resolving remote team conflict",                "backgroundScenario": "https://static.apero.vn/content/uploads/Home_video_call_setup_desk_202605151637_64cf8a7e4b.jpeg" },
        { "level": "B2", "order": 15, "phase": "Core",    "topic": "Influencer & Brand Deals",  "context": "Social Media", "lessonId": "9c68f773-5d6b-578c-966a-6fc7e6a15511", "lessonRef": "lesson.712", "scenarioTitle": "Disclosing sponsored post to audience",         "backgroundScenario": "https://static.apero.vn/content/uploads/Content_creator_studio_with_camera_202605161745_855b686e86.jpeg" },
        { "level": "B2", "order": 16, "phase": "Core",    "topic": "Building a Following",      "context": "Social Media", "lessonId": "de2b758e-a504-5e3b-ac36-c305da939aa8", "lessonRef": "lesson.670", "scenarioTitle": "Pitching content niche to audience",           "backgroundScenario": "https://static.apero.vn/content/uploads/Content_creator_studio_with_camera_202605161745_b4fda4be89.jpeg" },
        { "level": "B2", "order": 17, "phase": "Core",    "topic": "Creating Content",           "context": "Social Media", "lessonId": "97bdeeba-5f02-50a8-a952-8d394a88b86a", "lessonRef": "lesson.640", "scenarioTitle": "Writing Instagram photo caption",               "backgroundScenario": "https://static.apero.vn/content/uploads/Content_creator_home_studio_back_202605161738_b40350ada4.jpeg" },
        { "level": "B2", "order": 18, "phase": "Core",    "topic": "Engaging with Posts",        "context": "Social Media", "lessonId": "669860f9-5210-5b32-8caa-33b3b8542e72", "lessonRef": "lesson.658", "scenarioTitle": "Responding to negative comments professionally", "backgroundScenario": "https://static.apero.vn/content/uploads/Home_desk_lounge_pastel_render_202605161742_217584cb55.jpeg" },
        { "level": "B2", "order": 19, "phase": "Core",    "topic": "Creating Content",           "context": "Social Media", "lessonId": "f860e514-c4bf-5e70-a226-1ce20c359c43", "lessonRef": "lesson.646", "scenarioTitle": "Recording a podcast episode intro",             "backgroundScenario": "https://static.apero.vn/content/uploads/Content_creator_home_studio_back_202605161738_d4a655ab09.jpeg" },
        { "level": "B2", "order": 20, "phase": "Core",    "topic": "Engaging with Posts",        "context": "Social Media", "lessonId": "d9bd97ad-a625-5587-b84c-cc4d03b19741", "lessonRef": "lesson.664", "scenarioTitle": "Sharing and crediting creator's work",          "backgroundScenario": "https://static.apero.vn/content/uploads/Home_desk_lounge_pastel_render_202605161742_cec9cda37f.jpeg" },
        { "level": "C1", "order": 21, "phase": "Stretch", "topic": "Online Safety & Privacy",   "context": "Social Media", "lessonId": "1b1b7080-6587-56cd-8363-3ad44cbf5746", "lessonRef": "lesson.689", "scenarioTitle": "Reporting fake account or scam",                "backgroundScenario": "https://static.apero.vn/content/uploads/Group_study_room_with_table_202605161555_ae8028ee2e.jpeg" },
        { "level": "C1", "order": 22, "phase": "Stretch", "topic": "Building a Following",      "context": "Social Media", "lessonId": "d169fc72-83c6-5a01-9f5b-a9bfd2d51e1a", "lessonRef": "lesson.677", "scenarioTitle": "Collaborating with creator for growth",         "backgroundScenario": "https://static.apero.vn/content/uploads/Home_desk_lounge_pastel_render_202605161742_85d61cd09b.jpeg" },
        { "level": "C1", "order": 23, "phase": "Stretch", "topic": "Influencer & Brand Deals",  "context": "Social Media", "lessonId": "a8132588-b527-58e2-ba2c-945224b7485e", "lessonRef": "lesson.707", "scenarioTitle": "Negotiating paid brand partnership",           "backgroundScenario": "https://static.apero.vn/content/uploads/Meeting_room_with_desk_and_202605161751_ab8a937023.jpeg" },
        { "level": "C1", "order": 24, "phase": "Stretch", "topic": "Meetings & Presentations",  "context": "Work",         "lessonId": "18ac3568-f7ac-5637-9f04-c965421e71a6", "lessonRef": "lesson.029", "scenarioTitle": "Quarterly roadmap stakeholder presentation",    "backgroundScenario": "https://static.apero.vn/content/uploads/Corporate_boardroom_with_confere_202605141704_4_d82ac90de3.jpeg" },
        { "level": "C1", "order": 25, "phase": "Stretch", "topic": "Emails & Communication",    "context": "Work",         "lessonId": "b1b13a56-a943-538c-90d4-57b7bf1bc5fd", "lessonRef": "lesson.053", "scenarioTitle": "Introducing yourself to new client",           "backgroundScenario": "https://static.apero.vn/content/uploads/Office_lobby_reception_table_flo_202605141741_87649f7309.jpeg" },
        { "level": "C1", "order": 26, "phase": "Stretch", "topic": "Performance & Feedback",    "context": "Work",         "lessonId": "a8767084-451c-55e0-b32d-c07652869aeb", "lessonRef": "lesson.059", "scenarioTitle": "Feedback session with junior colleague",        "backgroundScenario": "https://static.apero.vn/content/uploads/Executive_office_with_desk_and_202605151624_497e1e4f21.jpeg" },
        { "level": "C1", "order": 27, "phase": "Stretch", "topic": "Online Safety & Privacy",   "context": "Social Media", "lessonId": "99ae8464-9236-502f-97e1-9b04e9e3a84c", "lessonRef": "lesson.695", "scenarioTitle": "Setting social platform privacy settings",      "backgroundScenario": "https://static.apero.vn/content/uploads/Corporate_office_interior_desk_l_202605141621_d1ecf54804.jpeg" },
        { "level": "C1", "order": 28, "phase": "Stretch", "topic": "Building a Following",      "context": "Social Media", "lessonId": "f796149c-410d-5d34-b2d4-9d3f65020398", "lessonRef": "lesson.683", "scenarioTitle": "Analysing follower engagement data",           "backgroundScenario": "https://static.apero.vn/content/uploads/Home_desk_lounge_pastel_render_202605161742_3b605be40f.jpeg" },
        { "level": "C1", "order": 29, "phase": "Stretch", "topic": "Influencer & Brand Deals",  "context": "Social Media", "lessonId": "aa43edf1-4e75-5102-9452-34cfc8270529", "lessonRef": "lesson.719", "scenarioTitle": "Declining conflicting brand deal",              "backgroundScenario": "https://static.apero.vn/content/uploads/Home_desk_lounge_pastel_render_202605161742_b6d15880dd.jpeg" },
        { "level": "C1", "order": 30, "phase": "Stretch", "topic": "Online Safety & Privacy",   "context": "Social Media", "lessonId": "93cfe850-4cdf-55c4-986b-b06f986f3317", "lessonRef": "lesson.701", "scenarioTitle": "Online safety talk with youth",                 "backgroundScenario": "https://static.apero.vn/content/uploads/Counselling_office_with_couch_bo_202605161442_bd0d673ef5.jpeg" }
      ],
      "checkpoints": [
        { "type": "phase_start",   "message": "Interview English begins now",              "atLesson": 1 },
        { "type": "level_up",      "message": "Stepping into B1 meeting talk",             "atLesson": 3 },
        { "type": "level_up",      "message": "First taste: core interview skills",        "atLesson": 11 },
        { "type": "midpoint",      "message": "Halfway — remote work momentum",            "atLesson": 15 },
        { "type": "level_up",      "message": "Previewing advanced negotiation language",  "atLesson": 21 },
        { "type": "final_stretch", "message": "Strong start — career ready",               "atLesson": 26 }
      ],
      "first3Details": [
        {
          "level": "A2",
          "order": 1,
          "phase": "Warm-up",
          "lessonId": "fc83bce4-ea54-5cb9-abbe-10970619aad5",
          "lessonRef": "lesson.002",
          "topicName": "HR & Recruitment",
          "contextName": "Work",
          "scenarioTitle": "Tech company HR phone screen",
          "scenarioDescription": "Today you are going to attend a job interview at a local company.",
          "introLesson": "Hi Alex! To reach your goal of improving English for job interviews, let's kick off with your first lesson today. You smooth your shirt and take a deep breath as you walk into the bright office.",
          "timeTalk": 300,
          "timeQuiz": 150,
          "setup": "You are a professional HR interviewer at a tech company conducting an interview. Speak in a polite, structured, and evaluative tone. Ask the learner questions about their background, product experience, and motivation.",
          "vocabularies": [
            { "vocabRef": "vocab.002",  "vocabularyDisplay": "interview", "wordType": "noun/verb", "phonetic": "/ˈɪntəvjuː/",  "definitionTarget": "a formal conversation to assess suitability", "definitionNative": "phỏng vấn",    "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_002_49e62a2301.mp3" },
            { "vocabRef": "vocab.722",  "vocabularyDisplay": "schedule",  "wordType": "noun/verb", "phonetic": "/ˈʃedjuːl/",   "definitionTarget": "a plan of times; to arrange a time",          "definitionNative": "lịch trình",   "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_722_dc4e427967.mp3" },
            { "vocabRef": "vocab.1441", "vocabularyDisplay": "meeting",   "wordType": "noun",      "phonetic": "/ˈmiːtɪŋ/",    "definitionTarget": "a gathering of people to discuss",            "definitionNative": "cuộc họp",     "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_1441_43be766286.mp3" },
            { "vocabRef": "vocab.2161", "vocabularyDisplay": "apply",     "wordType": "adverb",    "phonetic": null,            "definitionTarget": "(see: apply)",                                "definitionNative": "apply",        "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_2161_e3c29f0513.mp3" },
            { "vocabRef": "vocab.2881", "vocabularyDisplay": "salary",    "wordType": "noun",      "phonetic": "/ˈsæləri/",    "definitionTarget": "a fixed regular payment from an employer",    "definitionNative": "lương",        "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_2881_fd0717ddaa.mp3" }
          ],
          "phrases": [
            { "phraseRef": "phrase.002",  "text": "I would like to know more about HR & Recruitment.", "meaningTarget": "A polite request for more information on a subject.", "meaningNative": "Tôi muốn tìm hiểu thêm về Tuyển dụng nhân sự.",      "phraseAudio": "https://static.apero.vn/content/uploads/phrase_002_cc3b593a17.mp3",  "context": null },
            { "phraseRef": "phrase.722",  "text": "Could you help me with this, please?",              "meaningTarget": "A polite request for assistance.",                    "meaningNative": "Bạn có thể giúp tôi với việc này được không?",       "phraseAudio": "https://static.apero.vn/content/uploads/phrase_722_480cbad9c9.mp3",  "context": null },
            { "phraseRef": "phrase.1441", "text": "I understand. Thank you very much.",                "meaningTarget": "Confirming comprehension and expressing gratitude.",   "meaningNative": "Tôi hiểu. Cảm ơn bạn rất nhiều.",                   "phraseAudio": "https://static.apero.vn/content/uploads/phrase_1441_3323f8de89.mp3", "context": null }
          ],
          "missions": [
            { "missionRef": "mission.002",  "order": 1, "title": "Introduce yourself briefly and mention your role.",        "intro": "Introduce yourself and your role." },
            { "missionRef": "mission.722",  "order": 2, "title": "Ask one simple question about HR & Recruitment.",          "intro": "Ask one question about HR." },
            { "missionRef": "mission.1441", "order": 3, "title": "Use a short phrase to express a preference or feeling.",   "intro": "Share a short preference or feeling." }
          ],
          "backgroundScenario": "https://static.apero.vn/content/uploads/test_15_e4650b8956.png"
        },
        {
          "level": "A2",
          "order": 2,
          "phase": "Warm-up",
          "lessonId": "a6f09c6b-4785-501c-b7ba-79e277b0ecf1",
          "lessonRef": "lesson.020",
          "topicName": "Meetings & Presentations",
          "contextName": "Work",
          "scenarioTitle": "Leading weekly team stand-up",
          "scenarioDescription": "Leading a weekly team stand-up meeting",
          "introLesson": "The room is quiet except for the soft hum of the projector. You stand up and look at your team, ready to share your update. It is time to speak.",
          "timeTalk": 300,
          "timeQuiz": 150,
          "setup": "You are a team lead facilitating a weekly stand-up meeting. Prompt each team member to share their update: what they did, what they plan to do, and any blockers.",
          "vocabularies": [
            { "vocabRef": "vocab.020",  "vocabularyDisplay": "agenda",    "wordType": "noun",      "phonetic": "/əˈdʒendə/",   "definitionTarget": "a list of items to be discussed",             "definitionNative": "chương trình nghị sự", "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_020_795b1c93d6.mp3" },
            { "vocabRef": "vocab.740",  "vocabularyDisplay": "summary",   "wordType": "noun",      "phonetic": "/ˈsʌməri/",    "definitionTarget": "a brief account of main points",              "definitionNative": "tóm tắt",             "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_740_f108859150.mp3" },
            { "vocabRef": "vocab.1459", "vocabularyDisplay": "report",    "wordType": "verb/noun", "phonetic": "/rɪˈpɔːt/",    "definitionTarget": "to give an account of; an official statement", "definitionNative": "báo cáo",             "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_1459_e041ba58e6.mp3" },
            { "vocabRef": "vocab.2179", "vocabularyDisplay": "discuss",   "wordType": "verb",      "phonetic": "/dɪˈskʌs/",    "definitionTarget": "to talk about a topic in detail",             "definitionNative": "thảo luận",           "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_2179_077a4b13eb.mp3" },
            { "vocabRef": "vocab.2899", "vocabularyDisplay": "schedule",  "wordType": "noun/verb", "phonetic": "/ˈʃedjuːl/",   "definitionTarget": "a plan of times; to arrange a time",          "definitionNative": "lịch trình",          "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_2899_7cde7c6214.mp3" }
          ],
          "phrases": [
            { "phraseRef": "phrase.020",  "text": "I would like to know more about Meetings & Presentations.", "meaningTarget": "A polite request for more information on a subject.", "meaningNative": "Tôi muốn tìm hiểu thêm về Họp và Thuyết trình.",   "phraseAudio": "https://static.apero.vn/content/uploads/phrase_020_c11fa0abe5.mp3",  "context": null },
            { "phraseRef": "phrase.740",  "text": "Could you help me with this, please?",                      "meaningTarget": "A polite request for assistance.",                    "meaningNative": "Bạn có thể giúp tôi với việc này được không?",       "phraseAudio": "https://static.apero.vn/content/uploads/phrase_740_a6e08507f2.mp3",  "context": null },
            { "phraseRef": "phrase.1459", "text": "I understand. Thank you very much.",                        "meaningTarget": "Confirming comprehension and expressing gratitude.",   "meaningNative": "Tôi hiểu. Cảm ơn bạn rất nhiều.",                   "phraseAudio": "https://static.apero.vn/content/uploads/phrase_1459_e5208dbef4.mp3", "context": null }
          ],
          "missions": [
            { "missionRef": "mission.020",  "order": 1, "title": "Introduce yourself briefly and mention your role.",        "intro": "Introduce yourself and your role." },
            { "missionRef": "mission.740",  "order": 2, "title": "Ask one simple question about Meetings & Presentations.", "intro": "Ask a question about meetings." },
            { "missionRef": "mission.1459", "order": 3, "title": "Use a short phrase to express a preference or feeling.",  "intro": "Share a feeling or preference." }
          ],
          "backgroundScenario": "https://static.apero.vn/content/uploads/Open_plan_office_stand_up_area_202605141627_4_5ccdb51b7d_jpg_202605151549_1543858601.jpeg"
        },
        {
          "level": "B1",
          "order": 3,
          "phase": "Bridge",
          "lessonId": "1e721a3f-8cfc-591a-9b0d-7e5df0b82db6",
          "lessonRef": "lesson.075",
          "topicName": "Remote Work & Teamwork",
          "contextName": "Work",
          "scenarioTitle": "Remote onboarding via video call",
          "scenarioDescription": "Onboarding a new remote team member via video call",
          "introLesson": "You adjust your camera, the soft click of the lens focusing breaking the quiet of your room. A notification pops up on your screen: the new team is joining the call. You smile, ready to introduce yourself.",
          "timeTalk": 420,
          "timeQuiz": 210,
          "setup": "You are a new remote team member joining via video call for your first onboarding session. Ask questions about tools, workflows, team culture, and expectations.",
          "vocabularies": [
            { "vocabRef": "vocab.075",  "vocabularyDisplay": "asynchronous", "wordType": "adjective", "phonetic": null,                    "definitionTarget": "(see: asynchronous)",               "definitionNative": "asynchronous",            "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_075_70d10eb043.mp3" },
            { "vocabRef": "vocab.795",  "vocabularyDisplay": "productivity", "wordType": "noun",      "phonetic": "/ˌprɒdʌkˈtɪvɪti/",    "definitionTarget": "the efficiency of output",          "definitionNative": "năng suất",               "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_795_29a18f0499.mp3" },
            { "vocabRef": "vocab.1514", "vocabularyDisplay": "accountability","wordType": "noun",     "phonetic": "/əˌkaʊntəˈbɪlɪti/",   "definitionTarget": "responsibility for one's actions",  "definitionNative": "trách nhiệm giải trình",  "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_1514_ec77f0c010.mp3" },
            { "vocabRef": "vocab.2234", "vocabularyDisplay": "distributed",  "wordType": "adjective", "phonetic": null,                    "definitionTarget": "(see: distributed)",                "definitionNative": "distributed",             "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_2234_a62b174948.mp3" },
            { "vocabRef": "vocab.2954", "vocabularyDisplay": "facilitate",   "wordType": "verb",      "phonetic": "/fəˈsɪlɪteɪt/",        "definitionTarget": "to make an action easier",          "definitionNative": "tạo điều kiện",           "vocabAudioUrl": "https://static.apero.vn/content/uploads/vocab_2954_a0f1fefe31.mp3" }
          ],
          "phrases": [
            { "phraseRef": "phrase.075",  "text": "I have some experience with Remote Work & Teamwork and I am keen to learn more.", "meaningTarget": "Sharing relevant experience and showing enthusiasm to develop further.", "meaningNative": "Tôi có một số kinh nghiệm về Làm việc từ xa và rất muốn học hỏi thêm.", "phraseAudio": "https://static.apero.vn/content/uploads/phrase_075_a8f839096b.mp3", "context": null },
            { "phraseRef": "phrase.795",  "text": "Could you explain that in a little more detail, please?",                        "meaningTarget": "A polite request for a more thorough explanation.",                       "meaningNative": "Bạn có thể giải thích điều đó chi tiết hơn một chút được không?",  "phraseAudio": "https://static.apero.vn/content/uploads/phrase_795_c30b0a60c7.mp3",  "context": null },
            { "phraseRef": "phrase.1514", "text": "I would be happy to help with that.",                                            "meaningTarget": "Expressing willingness and enthusiasm to offer assistance.",               "meaningNative": "Tôi rất vui lòng giúp đỡ điều đó.",                               "phraseAudio": "https://static.apero.vn/content/uploads/phrase_1514_dc8d63c03a.mp3", "context": null }
          ],
          "missions": [
            { "missionRef": "mission.075",  "order": 1, "title": "Describe your experience or background related to Remote Work & Teamwork.",              "intro": "Share your remote work experience." },
            { "missionRef": "mission.795",  "order": 2, "title": "Explain one key idea about the Onboarding a new remote team member via video call situation.", "intro": "Explain one onboarding idea." },
            { "missionRef": "mission.1514", "order": 3, "title": "Ask a follow-up question to continue the conversation.",                                    "intro": "Ask a follow-up question." }
          ],
          "backgroundScenario": "https://static.apero.vn/content/uploads/Home_video_call_setup_desk_202605151637_4077c1b610.jpeg"
        }
      ]
    },
    "overallScoreCache": null,
    "pathVersion": 8,
    "tokenVersion": 0,
    "isActive": true,
    "metadata": null,
    "createdAt": "2026-05-20T04:51:49.616Z",
    "updatedAt": "2026-05-22T04:39:04.567Z",
    "deletedAt": null,
    "weeklyLessonsCompleted": 2
  },
  "timestamp": "22/05/2026 13:42:59",
  "path": "/api/v1/auth/me",
  "traceId": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
}
```

### 10.2 Key Response Fields

| Field | Type | Description |
| ----- | ---- | ----------- |
| `data.weeklyLessonsCompleted` | `number` | Lessons completed since Monday 00:00:00 UTC of the current week, counted on the **current learning path version only** — re-onboarding (path regeneration) resets this to `0` because old-path completions are excluded |
| `data.learningPath.lwRequired` | `number` | Weekly lesson target — lessons/week needed to hit the goal on time |
| `data.learningPath.target` | `string` | User's learning goal text |
| `data.learningPath.lessons` | `array` | Ordered list of lessons in this user's path |
| `data.learningPath.totalLessonsToTarget` | `number` | Total lessons in this path to reach target CEFR level |
| `data.learningPath.totalLessonsJourney` | `number` | Total lessons available in the content library |

### 10.3 Target Widget Mapping

```
Target label       → data.learningPath.target
This week's target → data.weeklyLessonsCompleted / data.learningPath.lwRequired lessons
```

### 10.4 Failure Cases

| Condition     | HTTP | errorCode |
| ------------- | ---- | --------- |
| No token      | 401  | `ERR15`   |
| Token expired | 401  | `ERR108`  |

---

## 11. Explore Flow

### Complete Flow Overview

```
1. GET  /api/v1/explore/contexts                                  → chọn context
2. GET  /api/v1/explore/contexts/:contextId/topics                → chọn scenario + level (lấy lessonId)
2.5 GET /api/v1/learning/lessons/:lessonId?source=explore         → fetch lesson detail (bypass LP lock)
3. POST /api/v1/conversations  { source: "EXPLORE", lessonId }    → tạo session
4. GET  /api/v1/stream/:conversationId                            → Talk (SSE)
5. GET  /api/v1/stream/:conversationId                            → Quiz (SSE)
6. POST /api/v1/session/:conversationId/score                     → chấm điểm + lưu completion tự động
7. POST /api/v1/explore/scenarios/:scenarioId/reset               → (optional) reset progress
```

> Bước 3–6 **reuse hoàn toàn LP pipeline** — chỉ khác là `source: "EXPLORE"` trong body tạo conversation.  
> Score trả về bình thường nhưng **không lưu DB**. `ExploreCompletion` ghi tự động trong bước 6.  
> Bước 2.5: `?source=explore` bắt buộc — không có param này sẽ trả `403 ERR107` nếu lesson đang LOCKED trong LP.  
> Bước 2.5: lesson ngoài LP chưa có dữ liệu cá nhân hoá → BE tự fallback về **content gốc từ seed** của lesson (`missions`/`vocabulary`/`phrases` lấy từ master assignments; mission `introAudioUrl` là `null`). `questions` **không fallback** — vẫn `[]` cho tới khi talk session kết thúc, giống LP. `intro`/`introAudioUrl` của lesson **luôn `null`** trong Explore (intro cá nhân hoá chỉ thuộc LP). Xem chi tiết tại [§5.3](#53-lesson-detail).

---

### 11.1 List Contexts

`GET /api/v1/explore/contexts`

**Auth:** Required

**Response:**
```json
{
  "statusCode": 200,
  "message": "Success",
  "data": [
    {
      "id": "64c75b68-95d8-58a9-bb8b-64916c0e8e24",
      "slug": "context.001",
      "name": "Work",
      "order": 1,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/work_48031bc4be.png",
      "topicCount": 5,
      "progressPercent": 1
    },
    {
      "id": "9c662fd6-8cc0-52ec-ad4c-5bec53160fb1",
      "slug": "context.002",
      "name": "Daily Life",
      "order": 2,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/daily_life_0618441295.png",
      "topicCount": 5,
      "progressPercent": 0
    },
    {
      "id": "2b75f354-56d7-562e-ae93-8dfb36db6242",
      "slug": "context.003",
      "name": "Travel",
      "order": 3,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/travel_76124bd781.png",
      "topicCount": 5,
      "progressPercent": 0
    },
    {
      "id": "ebcf361c-0830-5a12-a2d3-f97aa861b676",
      "slug": "context.004",
      "name": "Hobby",
      "order": 4,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/hobby_2597070dbb.png",
      "topicCount": 5,
      "progressPercent": 0
    },
    {
      "id": "44e1fffe-9491-5e63-8ea8-43058bd4579c",
      "slug": "context.005",
      "name": "Health",
      "order": 5,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/health_0aac02e909.png",
      "topicCount": 5,
      "progressPercent": 0
    },
    {
      "id": "2ab0d485-843d-5bbc-a363-951bddc1ba7a",
      "slug": "context.006",
      "name": "Finance",
      "order": 6,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/finance_f122044005.png",
      "topicCount": 5,
      "progressPercent": 0
    },
    {
      "id": "eef5b462-168f-5ea7-9fd2-48cd204afe4e",
      "slug": "context.007",
      "name": "Learning",
      "order": 7,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/learning_1bdee62939.png",
      "topicCount": 5,
      "progressPercent": 0
    },
    {
      "id": "991075ef-e725-50d2-a3e2-46140d0f5ec1",
      "slug": "context.008",
      "name": "Social Media",
      "order": 8,
      "thumbnailUrl": "https://static.apero.vn/content/uploads/social_media_ec5d0abea2.png",
      "topicCount": 5,
      "progressPercent": 0
    }
  ],
  "timestamp": "25/05/2026 18:05:05",
  "path": "/api/v1/explore/contexts"
}
```

**Errors:**
- `400` nếu user chưa cài `targetLanguageId`

---

### 11.2 List Topics & Scenarios

`GET /api/v1/explore/contexts/:contextId/topics`

**Auth:** Required

**Query params:**

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| `level` | `A1\|A2\|B1\|B2\|C1\|C2` | No | Filter `availableLessons` chỉ hiện level đó. Invalid value → 400 |

**Response:**
```json
{
  "data": [
    {
      "id": "uuid",
      "slug": "hr_recruitment",
      "name": "HR & Recruitment",
      "order": 1,
      "progressPercent": 33,
      "scenarios": [
        {
          "id": "uuid",
          "title": "Tech HR phone screen",
          "description": "...",
          "backgroundImg": "https://...",
          "completedCount": 2,
          "totalCount": 6,
          "progressPercent": 33,
          "state": "resume",
          "availableLessons": [
            { "lessonId": "uuid", "cefr": "A1", "cefrOrder": 1, "done": true,  "recommended": false },
            { "lessonId": "uuid", "cefr": "A2", "cefrOrder": 2, "done": true,  "recommended": false },
            { "lessonId": "uuid", "cefr": "B1", "cefrOrder": 3, "done": false, "recommended": true  },
            { "lessonId": "uuid", "cefr": "B2", "cefrOrder": 4, "done": false, "recommended": false },
            { "lessonId": "uuid", "cefr": "C1", "cefrOrder": 5, "done": false, "recommended": false },
            { "lessonId": "uuid", "cefr": "C2", "cefrOrder": 6, "done": false, "recommended": false }
          ]
        }
      ]
    }
  ]
}
```

**`state` values:**

| Value | Condition | Ý nghĩa |
|-------|-----------|---------|
| `start` | `completedCount == 0` | Chưa học bài nào |
| `resume` | `0 < completedCount < totalCount` | Đang học dở |
| `start_over` | `completedCount == totalCount` | Đã hoàn thành tất cả |

> `done: true` không block replay — user vẫn có thể chọn lại bất kỳ level.

---

### 11.3 Start Explore Session

Reuse endpoint `POST /api/v1/conversations` với thêm `source: "EXPLORE"`:

```json
{
  "lessonId": "fc83bce4-ea54-5cb9-abbe-10970619aad5",
  "source": "EXPLORE"
}
```

Sau đó stream Talk → Quiz → Score **y hệt LP** (xem Section 5.4–5.8).

> **Khác LP:** Score trả về bình thường nhưng **không lưu vào DB**.  
> `ExploreCompletion` ghi tự động khi `POST /api/v1/learning/session/:conversationId/score` thành công.  
> Client **không cần** gọi thêm API completion riêng.

---

### 11.4 Reset Scenario Progress

`POST /api/v1/explore/scenarios/:scenarioId/reset`

**Auth:** Required

**Response:** `{ "data": { "success": true } }`

**Errors:**
- `404` — `scenarioId` không tồn tại
- `400` — đang có session chưa hoàn thành thuộc scenario này

---

## 12. Update User Profile

### 12.1 PATCH /api/v1/auth/me

Cập nhật thông tin cá nhân của user đang đăng nhập.

```
PATCH /api/v1/auth/me
Authorization: Bearer <accessToken>
Content-Type: application/json
```

**Request body** (tất cả fields đều optional — chỉ gửi field cần thay đổi):

```json
{
  "displayName": "Nguyen Van A",
  "avatar": "https://cdn.example.com/avatar.jpg",
  "nativeLocale": "vi",
  "timezone": "Asia/Ho_Chi_Minh",
  "email": "user@example.com"
}
```

**Success — HTTP 200**

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "deviceId": "device-abc-123",
    "displayName": "Nguyen Van A",
    "avatar": "https://cdn.example.com/avatar.jpg",
    "nativeLocale": "vi",
    "timezone": "Asia/Ho_Chi_Minh",
    "email": "user@example.com",
    "isActive": true,
    "createdAt": "2026-05-18T00:00:00.000Z",
    "updatedAt": "2026-05-26T08:00:00.000Z"
  }
}
```

---

### 12.2 Supported Fields

| Field | Type | Description |
|-------|------|-------------|
| `displayName` | `string` | Tên hiển thị của user |
| `avatar` | `string` | URL ảnh đại diện |
| `nativeLocale` | `string` | Ngôn ngữ mẹ đẻ (xem 12.3) |
| `timezone` | `string` | Timezone string (e.g. `"Asia/Ho_Chi_Minh"`) |
| `email` | `string` | Địa chỉ email (unique) |

> Chỉ gửi các field cần cập nhật. Field không gửi sẽ giữ nguyên giá trị cũ.

---

### 12.3 Supported Native Locales

`nativeLocale` ảnh hưởng trực tiếp đến nội dung trả về trong lesson (định nghĩa vocab/phrase) và AI score feedback sau session.

| Code | Language |
|------|----------|
| `vi` | Tiếng Việt |
| `ja` | 日本語 |
| `ko` | 한국어 |
| `zh` | 中文 |
| `en` | English |
| `th` | ภาษาไทย |
| `pt` | Português |
| `es` | Español |
| `fr` | Français |
| `de` | Deutsch |
| `hi` | हिन्दी |

> **Effect timing:** Ngay lập tức — lesson mở sau khi save sẽ dùng locale mới.  
> **Phạm vi:** Chỉ ảnh hưởng vocab/phrase definitions và AI score summary. UI labels/navigation vẫn giữ tiếng Anh.

---

### 12.4 Failure Cases

| Condition | HTTP | errorCode | Message |
|-----------|------|-----------|---------|
| No token / token expired | 401 | `ERR15` / `ERR108` | Unauthorized |
| `nativeLocale` không hợp lệ | 400 | `ERR16` | `"nativeLocale must be one of the allowed values"` |
| `email` đã tồn tại (unique conflict) | 409 | `ERR111` | Email already exists |

---

## 13. Onboarding qua Funnel + FunnelFox/Stripe (No-Auth → Sync)

Cho phép người dùng hoàn tất onboarding và mua gói trên web (funnel) **trước khi cài app**. Khi mở app lần đầu và đăng nhập, gói đã mua sẽ được gắn vào tài khoản trên máy.

> ⚠️ **2026-06-05 — Merge onboarding đang TẮT:** bước nhận diện (`/stripe/register`) hiện **chỉ định danh email + gắn gói đã mua**; dữ liệu onboarding/learning-path làm trên funnel **không** được đồng bộ về máy nữa — người dùng vẫn onboarding trong app như bình thường.

> Mỗi email tương ứng **đúng một tài khoản**. Người dùng dùng cùng một email ở funnel và ở app để hệ thống nhận diện.

### 13.1 Tổng quan luồng

```
[WEB / FUNNEL]  — không cần đăng nhập, do web đảm nhiệm
  1. Người dùng nhập email + làm onboarding
        → POST /api/v1/learning/onboarding/funnelfox
  2. Người dùng thanh toán gói bằng email đó

[APP]  — phần mobile cần triển khai
  3. Đăng nhập bằng thiết bị
        → POST /api/v1/auth/login
  4. Gửi email đã dùng ở funnel để nhận diện
        → POST /api/v1/subscriptions/stripe/register
        → gói đã mua được gắn vào tài khoản trên máy
          (KHÔNG đồng bộ dữ liệu onboarding — merge đang tắt)
```

> Sau bước 4, **không cần đăng nhập lại** — token nhận ở bước 3 vẫn dùng được. Gọi `GET /api/v1/subscriptions/current` để xem gói đã mua.

### 13.2 Step 1 — FunnelFox Onboarding (no auth)

```
POST /api/v1/learning/onboarding/funnelfox
```

Không có header `Authorization`, và **không cần API Signature** (endpoint được miễn check signature [§9](#9-api-signature) — bỏ qua `x-api-signature`/`x-api-timestamp`). Body giống [§5.1 Onboarding](#51-onboarding) **+ `email` bắt buộc**.

```json
{
  "email": "user@example.com",
  "l1_language": "vi",
  "targetLanguage": "en",
  "current_cefr": "A1",
  "user_name": "Minh"
}
```

| Field   | Type   | Required | Notes |
| ------- | ------ | -------- | ----- |
| `email` | string | **Yes**  | Email hợp lệ. Dùng để nhận diện tài khoản; phải trùng với email dùng khi thanh toán. |
| (còn lại) | — | — | Giống hệt [§5.1 Onboarding](#51-onboarding). |

**Hành vi**
- Tạo (hoặc dùng lại) tài khoản gắn với email, rồi chạy **đúng onboarding như §5.1** (sinh learning path, mở lessons 1–3). Phản hồi là `pathData` giống §5.1. Không trả token.
- **Gọi lại cùng email**: nếu email **không có gói đang hoạt động** (chưa mua, hoặc gói **đã hết hạn**) → onboarding chạy lại và cập nhật learning path mới (giống re-onboarding ở §5.1) — phục vụ luồng **mua lại**: hết hạn → quay lại funnel re-onboard → mua gói mới → định danh lại. Nếu email **đang có gói active** → `409 ERR111`.
- Guard active-sub check trên **cả** account OnB lẫn device account đã định danh email (sau [§13.4 stripe/register](#134-step-3--vào-app-đăng-nhập--nhận-diện)). Khi re-onboard sau định danh, email **vẫn thuộc device account** (không bị giật về account OnB) — learning path trên máy người dùng không bị ảnh hưởng.

**Failure cases**

| Condition | HTTP | errorCode | Message |
| --------- | ---- | --------- | ------- |
| Email đang có **gói active** (trên account OnB hoặc device account đã định danh) | 409 | `ERR111` | `"Email X already has an active subscription"` |
| Body không hợp lệ (như §5.1) | 400 | `ERR16` | thông báo theo field |

### 13.3 Step 2 — Thanh toán trên funnel

Người dùng thanh toán gói ngay trên web funnel bằng email đã nhập. **App không gọi API nào ở bước này.**

### 13.4 Step 3 — Vào app: đăng nhập + nhận diện

Đây là phần **mobile cần triển khai**. Sau khi đăng nhập bằng thiết bị ([§4.1 Login](#41-login)) và có token, gửi email đã dùng ở funnel:

```
POST /api/v1/subscriptions/stripe/register
Authorization: Bearer <accessToken>
```

```json
{ "email": "user@example.com" }
```

Kết quả (quan sát được từ client):

- Gói đã mua trên funnel được **gắn vào tài khoản hiện tại** → sau đó `GET /api/v1/subscriptions/current` trả về gói đang hoạt động.
- Email được **set vào tài khoản trên máy** — **mỗi email chỉ định danh được 1 device tại một thời điểm**: device thứ hai gọi cùng email chỉ bị `409 ERR111` khi device đang giữ email **còn gói Stripe active**; gói **hết hạn** → định danh được trên device mới, email **chuyển sang device mới** (device cũ mất email — phục vụ luồng mua lại: hết hạn → re-onboard funnel → mua gói mới → định danh lại). Gọi lại từ chính device đã định danh vẫn ok (idempotent).
- Chiều ngược lại cũng bị khoá — **mỗi device chỉ giữ 1 danh tính tại một thời điểm**: device đã định danh với một email mà gói Stripe của nó **còn active** thì gọi register với **email khác** bị `409 ERR111` (`"Device already identified with another email that has an active subscription"`). Chỉ đổi được email khi gói của email cũ **hết hạn**.
- ~~Dữ liệu onboarding + learning path đã làm ở funnel được đồng bộ về tài khoản~~ — **merge đang TẮT (2026-06-05)**: endpoint chỉ định danh + gắn gói; người dùng onboarding trong app như bình thường.
- **Token không đổi** — tiếp tục dùng token đã có sau khi đăng nhập.

> **Điều kiện:** chỉ định danh được trên **thiết bị chưa có subscription**. Nếu thiết bị hiện tại **đã có gói đang hoạt động** (vd Apple sub từ kênh khác) thì server trả `409 ERR111` — hãy dùng funnel purchase đó để định danh trên **một thiết bị khác (còn trắng)**.

**Response — `201 Created`** (mẫu thật capture từ server)

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "user": {
      "id": "doc_midas_user_001",
      "externalUserId": "11111111-1111-1111-1111-111111111111",
      "externalPSPUserId": "cus_DOC123",
      "email": "user@example.com",
      "isShadow": false,
      "packageId": null,
      "createdAt": "2026-06-02T10:09:14.192Z",
      "updatedAt": "2026-06-02T10:09:14.192Z"
    }
  },
  "timestamp": "02/06/2026 17:09:45",
  "path": "/api/v1/subscriptions/stripe/register",
  "traceId": "be6e46c3-52cd-4d53-a876-27f04275beb9"
}
```

Khi email **chưa nhận diện được** ở Midas (chưa thanh toán xong, hoặc đã thuộc tài khoản khác), server vẫn trả **`201`** với `user = null` — **không** ném lỗi:

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": { "user": null },
  "timestamp": "02/06/2026 17:09:44",
  "path": "/api/v1/subscriptions/stripe/register",
  "traceId": "e1720bc8-9360-4c23-a178-478c4ab12489"
}
```

Các field trong `data`:

| Field | Type | Ý nghĩa |
| ----- | ---- | ------- |
| `user` | object \| null | Bản ghi user phía Midas. `null` khi chưa nhận diện được email (chưa thanh toán xong / email thuộc tài khoản khác). |
| `user.id` | string | ID user trong Midas. |
| `user.externalUserId` | string | = `userId` của tài khoản app (trùng `id` user trong DB business). |
| `user.externalPSPUserId` | string \| null | Stripe customer id, dạng `cus_...`; `null` nếu chưa có giao dịch Stripe. |
| `user.email` | string \| null | Email đã gắn. |
| `user.isShadow` | boolean | User ẩn (chưa bind thiết bị thật) hay không. |
| `user.packageId` | string \| null | Gói tham chiếu (nếu có). |
| `user.createdAt` / `user.updatedAt` | string (ISO) | Thời điểm tạo/cập nhật. |

> **Lưu ý:** đọc `data.user != null` để biết đã nhận diện thành công. Field `synced` đã bị **bỏ** từ 2026-06-05 (merge onboarding tắt).

**Failure cases** (lỗi riêng của endpoint)

| Condition | HTTP | errorCode | Message |
| --------- | ---- | --------- | ------- |
| Thiết bị đã có subscription đang hoạt động (vd Apple sub) | 409 | `ERR111` | `"Device already has an active subscription; register the funnel purchase on a new device"` |
| Thiết bị **đã định danh với một email khác** và gói Stripe của email đó **còn active** (chỉ đổi email được khi gói hết hạn; gọi lại với chính email đang giữ vẫn ok) | 409 | `ERR111` | `"Device already identified with another email that has an active subscription"` |
| Email đã được định danh cho **một thiết bị khác** và thiết bị đó **còn gói Stripe active** (gói hết hạn → không chặn, email chuyển sang device mới) | 409 | `ERR111` | `"Email already identified on another device"` |
| `email` sai định dạng / thiếu | 400 | `ERR16` | `"email must be an email"` |

### 13.5 Lưu ý cho client

- **Dùng cùng một email** ở funnel (Step 1) và khi gọi `/stripe/register` (Step 4). Email khác nhau sẽ không nhận diện được tài khoản đã onboarding/đã mua.
- **Mỗi email một tài khoản**: nếu email đã có gói đang hoạt động, gọi lại onboarding funnelfox (Step 1) sẽ bị chặn `409 ERR111`. Ở Step 4, nếu email chưa nhận diện được (chưa thanh toán xong hoặc đã thuộc tài khoản khác), `/stripe/register` trả `201` với `data.user = null` — client coi như **chưa** nhận diện được, thử lại sau.
- **Không đăng nhập lại** sau Step 4 — token hiện tại vẫn hợp lệ.
- Gói vừa mua có thể mất một chút thời gian mới hiển thị ở `/subscriptions/current` ([§15](#15-current-subscription--get-apiv1subscriptionscurrent)); nếu chưa thấy ngay, thử gọi lại sau ít giây.

---

## 14. Production Environment

> Base URL PROD: `https://api-chatbot-ai-iip505.aperogroup.ai/`

Credentials dưới đây dùng cho **môi trường PRODUCTION**. Cách build signature giống hệt DEV — xem [§9 API Signature](#9-api-signature); chỉ thay `apiKey` + `publicKey` bằng giá trị PROD bên dưới.

**Issued credentials for this app — môi trường PROD:**

| Credential | Value |
|------------|-------|
| `bundleId` | `com.ailanguagespeaking.aiconversation.practicespeaking` |
| `apiKey`   | `sk-4ZLEjHM1gpOMR5w7u3oQCf8hIMvPqf8Me9oyxy7oIaWgMiIza0` |

`publicKey` (PEM):

```
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAlKOSmu/5LE1S4cJROfkQ
BNeeo1lr2fRvHyyjGNkCl0NLLSvasEnXmTLh2nk+1t+N+QLlM5PhR6lR7VrFsV7B
O7pzm40V5MJGCV6JB+Muq5gAFvgpv8273tvnp9yhsi8rgKptJA2qzf8bpPchcofa
wIzOVssmKT8guio8nutSnh64eezqmKp/SKKassi3G/ol8g8W5umJMIKFT+uj8d+p
QYCDHhIH+Xvz0kIVWS2i7PWlEW7uIVs5HhhxaGiv5HbmEgyKy7+kFesQD8tsc8RZ
SFeUiJ5TfyP+aG2cHKeVIZ9M3g29u8fmaekH8+98GrcJVCqMQn1SqyWbWIA+mg6S
awIDAQAB
-----END PUBLIC KEY-----
```

> ⚠️ **Lưu ý:** `apiKey` + `publicKey` của DEV ([§9.2](#92-how-it-works)) và PROD **không dùng lẫn** được — gọi PROD bằng key DEV (hoặc ngược lại) sẽ trả `400 ERR02` (Invalid keyId).

---

## 15. Current Subscription — `GET /api/v1/subscriptions/current`

```
GET /api/v1/subscriptions/current
```

Auth required. Trả về trạng thái subscription hiện tại của **tất cả provider**, gồm 2 khối:

Cả 2 khối đều **passthrough nguyên response Midas — CÙNG SHAPE** (`customer` / `allSubscriptions` / `byProvider` / `currentSubscriptions` / `hasMultipleActiveWarning`):

| Khối | Gắn theo | Midas query |
|---|---|---|
| `apple` | **Thiết bị** | `GET /subscriptions?externalUserId={deviceId}` — Midas biết sub qua webhook Apple, định danh bằng `appAccountToken = deviceId` mobile gắn lúc mua |
| `stripe` | **Tài khoản** | `GET /subscriptions?externalUserId={userId}` — có dữ liệu sau khi định danh email qua `POST /subscriptions/stripe/register` ([§13.4](#134-step-3--vào-app-đăng-nhập--nhận-diện)) |

> ⚠️ **Điều kiện bắt buộc cho khối `apple` (từ 2026-06-06):** mobile **phải gắn `appAccountToken = deviceId`** (UUID) khi mua IAP qua StoreKit. Thiếu token này thì Midas không định danh được sub thuộc device nào → khối `apple` mãi rỗng dù đã mua. Sau khi mua, sub xuất hiện khi webhook Apple→Midas ngấm (thường vài giây) — nếu `/current` chưa thấy ngay, retry sau ít giây.

> **FE check "đang có gói":** `apple.currentSubscriptions.length > 0` **HOẶC** `stripe.currentSubscriptions.length > 0`.

**Response — có gói Stripe đang hoạt động (HTTP 200)** — thiết bị không có Apple sub (khối `apple` rỗng):

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "apple": {
      "customer": null,
      "allSubscriptions": [],
      "byProvider": [],
      "currentSubscriptions": [],
      "hasMultipleActiveWarning": false
    },
    "stripe": {
      "customer": {
        "id": "cmq1qqgyl0011mbtyvsppp3ou",
        "email": "checkstatsus@gmail.com",
        "externalPSPUserId": "cus_UeSzNfacD6ZeeE"
      },
      "allSubscriptions": [
        {
          "id": "cmq1qo34u000kmbtyog0sull9",
          "userId": "cmq1qqgyl0011mbtyvsppp3ou",
          "appName": null,
          "bundleId": "stripe.bundle",
          "productId": "prod_U1uM6dB0lEZ2Ex",
          "stripe_priceId": "price_1T6hcfJtql7mvlnt3gDZL1rB",
          "stripe_invoiceId": "in_1TfA37Jtql7mvlntiLzShSxk",
          "stripe_price": 999,
          "stripe_originalPrice": 999,
          "stripe_discount": 0,
          "paid": 999,
          "status": "ACTIVE",
          "autoRenew": true,
          "provider": "stripe",
          "currency": "usd",
          "externalId": "sub_1TfA3AJtql7mvlntbl5aRISV",
          "metadata": null,
          "startAt": "2026-06-06T02:33:25.000Z",
          "expiresAt": "2026-06-13T02:33:25.000Z",
          "cancelledAt": null,
          "lastEventAt": "2026-06-06T02:33:28.000Z",
          "lastEventId": "evt_1TfA3BJtql7mvlntm1l4HftD",
          "createdAt": "2026-06-06T02:33:30.846Z",
          "updatedAt": "2026-06-06T02:35:22.086Z",
          "computedStatus": "ACTIVE",
          "isCurrentlyActive": true
        }
      ],
      "byProvider": [
        {
          "provider": "stripe",
          "subscriptions": [
            {
              "id": "cmq1qo34u000kmbtyog0sull9",
              "userId": "cmq1qqgyl0011mbtyvsppp3ou",
              "appName": null,
              "bundleId": "stripe.bundle",
              "productId": "prod_U1uM6dB0lEZ2Ex",
              "stripe_priceId": "price_1T6hcfJtql7mvlnt3gDZL1rB",
              "stripe_invoiceId": "in_1TfA37Jtql7mvlntiLzShSxk",
              "stripe_price": 999,
              "stripe_originalPrice": 999,
              "stripe_discount": 0,
              "paid": 999,
              "status": "ACTIVE",
              "autoRenew": true,
              "provider": "stripe",
              "currency": "usd",
              "externalId": "sub_1TfA3AJtql7mvlntbl5aRISV",
              "metadata": null,
              "startAt": "2026-06-06T02:33:25.000Z",
              "expiresAt": "2026-06-13T02:33:25.000Z",
              "cancelledAt": null,
              "lastEventAt": "2026-06-06T02:33:28.000Z",
              "lastEventId": "evt_1TfA3BJtql7mvlntm1l4HftD",
              "createdAt": "2026-06-06T02:33:30.846Z",
              "updatedAt": "2026-06-06T02:35:22.086Z",
              "computedStatus": "ACTIVE",
              "isCurrentlyActive": true
            }
          ],
          "currentSubscription": {
            "id": "cmq1qo34u000kmbtyog0sull9",
            "userId": "cmq1qqgyl0011mbtyvsppp3ou",
            "appName": null,
            "bundleId": "stripe.bundle",
            "productId": "prod_U1uM6dB0lEZ2Ex",
            "stripe_priceId": "price_1T6hcfJtql7mvlnt3gDZL1rB",
            "stripe_invoiceId": "in_1TfA37Jtql7mvlntiLzShSxk",
            "stripe_price": 999,
            "stripe_originalPrice": 999,
            "stripe_discount": 0,
            "paid": 999,
            "status": "ACTIVE",
            "autoRenew": true,
            "provider": "stripe",
            "currency": "usd",
            "externalId": "sub_1TfA3AJtql7mvlntbl5aRISV",
            "metadata": null,
            "startAt": "2026-06-06T02:33:25.000Z",
            "expiresAt": "2026-06-13T02:33:25.000Z",
            "cancelledAt": null,
            "lastEventAt": "2026-06-06T02:33:28.000Z",
            "lastEventId": "evt_1TfA3BJtql7mvlntm1l4HftD",
            "createdAt": "2026-06-06T02:33:30.846Z",
            "updatedAt": "2026-06-06T02:35:22.086Z",
            "computedStatus": "ACTIVE",
            "isCurrentlyActive": true
          },
          "hasMultipleActive": false
        }
      ],
      "currentSubscriptions": [
        {
          "id": "cmq1qo34u000kmbtyog0sull9",
          "userId": "cmq1qqgyl0011mbtyvsppp3ou",
          "appName": null,
          "bundleId": "stripe.bundle",
          "productId": "prod_U1uM6dB0lEZ2Ex",
          "stripe_priceId": "price_1T6hcfJtql7mvlnt3gDZL1rB",
          "stripe_invoiceId": "in_1TfA37Jtql7mvlntiLzShSxk",
          "stripe_price": 999,
          "stripe_originalPrice": 999,
          "stripe_discount": 0,
          "paid": 999,
          "status": "ACTIVE",
          "autoRenew": true,
          "provider": "stripe",
          "currency": "usd",
          "externalId": "sub_1TfA3AJtql7mvlntbl5aRISV",
          "metadata": null,
          "startAt": "2026-06-06T02:33:25.000Z",
          "expiresAt": "2026-06-13T02:33:25.000Z",
          "cancelledAt": null,
          "lastEventAt": "2026-06-06T02:33:28.000Z",
          "lastEventId": "evt_1TfA3BJtql7mvlntm1l4HftD",
          "createdAt": "2026-06-06T02:33:30.846Z",
          "updatedAt": "2026-06-06T02:35:22.086Z",
          "computedStatus": "ACTIVE",
          "isCurrentlyActive": true
        }
      ],
      "hasMultipleActiveWarning": false
    }
  },
  "timestamp": "06/06/2026 09:35:27",
  "path": "/api/v1/subscriptions/current",
  "traceId": "832c166c-d870-4577-be5e-177ca22146c1"
}
```

> Object subscription **lặp lại nguyên vẹn** ở 4 chỗ: `allSubscriptions[]`, `byProvider[].subscriptions[]`, `byProvider[].currentSubscription`, `currentSubscriptions[]` — FE chỉ cần đọc **`currentSubscriptions`** (các gói đang hoạt động) cho UI; các khối còn lại phục vụ debug/lịch sử.

**Response — có gói Apple đang hoạt động (HTTP 200)** — thiết bị có IAP sub còn hạn, chưa định danh email (khối `stripe` rỗng). Khối `apple` **cùng shape** với `stripe`, item nằm trong `currentSubscriptions`:

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "apple": {
      "customer": {
        "id": "cmostoxxw004dch01n1g83x7n",
        "email": null,
        "externalPSPUserId": null
      },
      "allSubscriptions": [
        {
          "id": "cmostoxyg004fch01bpg7iduz",
          "userId": "cmostoxxw004dch01n1g83x7n",
          "appName": null,
          "bundleId": "stripe.bundle",
          "productId": "iip505.weekly.9.99",
          "stripe_priceId": null,
          "stripe_invoiceId": null,
          "stripe_price": 0,
          "stripe_originalPrice": 0,
          "stripe_discount": 0,
          "paid": 0,
          "status": "ACTIVE",
          "autoRenew": true,
          "provider": "apple-store",
          "currency": null,
          "externalId": "2000001162246591",
          "metadata": null,
          "startAt": "2026-06-05T16:08:29.868Z",
          "expiresAt": "2026-06-12T16:09:28.000Z",
          "cancelledAt": null,
          "createdAt": "2026-06-05T16:08:31.720Z",
          "updatedAt": "2026-06-06T16:08:41.664Z",
          "computedStatus": "ACTIVE",
          "isCurrentlyActive": true
        }
      ],
      "byProvider": [
        {
          "provider": "apple-store",
          "subscriptions": [{ "...": "item như trên, lặp lại nguyên vẹn" }],
          "currentSubscription": { "...": "item như trên" },
          "hasMultipleActive": false
        }
      ],
      "currentSubscriptions": [{ "...": "item như trên" }],
      "hasMultipleActiveWarning": false
    },
    "stripe": {
      "customer": null,
      "allSubscriptions": [],
      "byProvider": [],
      "currentSubscriptions": [],
      "hasMultipleActiveWarning": false
    }
  },
  "timestamp": "06/06/2026 14:25:01",
  "path": "/api/v1/subscriptions/current",
  "traceId": "585e8979-a67a-4e4a-97a7-bb93408195f1"
}
```

> **Apple sub HẾT HẠN:** item **vẫn nằm trong `allSubscriptions`** với `computedStatus: "EXPIRED"`, `isCurrentlyActive: false` (Midas tính theo `expiresAt` thời gian thực — `status` trong DB có thể vẫn là `"ACTIVE"` nếu webhook EXPIRED bị miss, **đừng tin field `status`**), nhưng `currentSubscriptions` **rỗng** và `byProvider[].currentSubscription = null`. FE chỉ cần nhìn `currentSubscriptions`.
>
> Item Apple khác item Stripe: `stripe_*` = `null`/`0`, `currency: null`, không có `lastEventAt`/`lastEventId`; `externalId` = `originalTransactionId` của Apple, `productId` = Apple product id.

**Response — không có gói nào (HTTP 200)** — cả 2 khối cùng dạng rỗng:

```json
{
  "statusCode": 200,
  "message": "Success",
  "data": {
    "apple": {
      "customer": null,
      "allSubscriptions": [],
      "byProvider": [],
      "currentSubscriptions": [],
      "hasMultipleActiveWarning": false
    },
    "stripe": {
      "customer": null,
      "allSubscriptions": [],
      "byProvider": [],
      "currentSubscriptions": [],
      "hasMultipleActiveWarning": false
    }
  },
  "timestamp": "06/06/2026 09:38:10",
  "path": "/api/v1/subscriptions/current",
  "traceId": "561986c8-c964-4850-8e42-e8133227f590"
}
```

> Khối `apple` trả dạng rỗng (`customer: null` + mảng rỗng) trong 2 trường hợp: **chưa từng có sub** trên thiết bị, hoặc mobile **quên gắn `appAccountToken`** lúc mua (Midas không định danh được). Sub **hết hạn** thì KHÔNG rỗng — xem note ở example trên.

**Khối `apple` và `stripe` — cùng cấu trúc**

| Field | Type | Description |
|---|---|---|
| `customer` | object \| null | User phía Midas, `{id, email, externalPSPUserId}`. `null` khi Midas chưa biết: khối `stripe` = chưa định danh email ([§13.4](#134-step-3--vào-app-đăng-nhập--nhận-diện)); khối `apple` = thiết bị chưa từng có sub. Với `apple`: `email`/`externalPSPUserId` thường `null` |
| `allSubscriptions` | array | Toàn bộ subscription (kể cả đã hết hạn/hủy — history) |
| `byProvider` | array | Nhóm theo provider: `{provider, subscriptions[], currentSubscription, hasMultipleActive}` |
| `currentSubscriptions` | array | **Chỉ các gói đang hoạt động** — FE đọc khối này |
| `hasMultipleActiveWarning` | boolean | `true` khi user có nhiều hơn 1 gói đang hoạt động (bất thường) |

**Subscription item (các field FE cần)**

| Field | Type | Description |
|---|---|---|
| `provider` | string | `"apple-store"` \| `"stripe"` \| ... |
| `productId` | string | Apple product id (vd `iip505.weekly.9.99`) hoặc Stripe product (`prod_...`) |
| `externalId` | string | Apple = `originalTransactionId`; Stripe = `subscription_id` (`sub_...`) |
| `stripe_priceId` | string \| null | Price trên Stripe — item Apple: `null` |
| `stripe_price`, `stripe_originalPrice`, `paid` | number | Giá tính bằng **cent** (999 = $9.99); `paid` = số tiền thực trả sau discount — item Apple: `0` |
| `stripe_discount` | number | Số cent được giảm — item Apple: `0` |
| `currency` | string \| null | Mã tiền tệ (vd `usd`) — item Apple: `null` |
| `status` | string | Trạng thái từ webhook provider (vd `ACTIVE`) — có thể stale nếu webhook miss, **đừng dùng để check active** |
| `computedStatus` | string | Trạng thái tính lại tại thời điểm đọc (đối chiếu `expiresAt`) — **ưu tiên field này** |
| `isCurrentlyActive` | boolean | Gói còn hiệu lực ngay lúc gọi API |
| `autoRenew` | boolean | Còn gia hạn tự động không (`false` sau khi user cancel) |
| `startAt` / `expiresAt` | string (ISO) | Hạn của chu kỳ hiện tại |
| `cancelledAt` | string \| null | Thời điểm user hủy (gói vẫn chạy đến `expiresAt`) |

**Failure cases**

| HTTP | errorCode | message | Khi nào |
|---|---|---|---|
| 401 | `ERR15` | `Unauthorized` | Thiếu/sai token |

**Lưu ý tích hợp**

- Gói vừa mua (funnel **hoặc** IAP Apple) có thể mất **vài giây** mới xuất hiện (webhook → Midas) — nếu chưa thấy, gọi lại sau ([§13.5](#135-lưu-ý-cho-client)).
- Khối `apple` gắn theo thiết bị, khối `stripe` gắn theo tài khoản — đổi thiết bị thì `apple` reset nhưng `stripe` vẫn theo email đã định danh.
- Cả 2 khối giờ đều hỏi **Midas trực tiếp** mỗi lần gọi — `POST /subscriptions/register` (Apple) **không còn bắt buộc** để `/current` thấy sub: chỉ cần mobile gắn `appAccountToken = deviceId` lúc mua là webhook tự định danh.
- `timestamp` của envelope endpoint này có định dạng `DD/MM/YYYY HH:mm:ss` (khác ISO ở các endpoint learning).

---

## 16. Text-to-Speech — `POST /api/v1/tts`

```
POST /api/v1/tts
```

Auth required. Chuyển văn bản thành giọng nói, trả URL audio. **Voice luôn là giọng mặc định** của hệ thống (cùng giọng với mọi luồng lesson/conversation) — không nhận tham số voice.

**Request**

```json
{
  "text": "Hello! Can you introduce yourself?"
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `text` | string | ✅ | Văn bản cần đọc |

**Response (HTTP 201)**

```json
{
  "statusCode": 201,
  "message": "Success",
  "data": {
    "audioUrl": "https://static.apero.vn/ai-core-tts/20260606/output/abc123_0.mp3"
  },
  "timestamp": "2026-06-06T10:00:00.000Z",
  "path": "/api/v1/tts",
  "traceId": "f4d1..."
}
```

| Field | Type | Description |
|---|---|---|
| `audioUrl` | string | URL HTTPS đầy đủ của file audio — dùng trực tiếp, không cần ghép CDN |

**Failure cases**

| HTTP | errorCode | message | Khi nào |
|---|---|---|---|
| 400 | `ERR16` | `text should not be empty` | `text` rỗng hoặc thiếu |
| 401 | `ERR15` | `Unauthorized` | Thiếu/sai token |
| 500 | `ERR19` | `TTS synthesis failed` | Workflow TTS lỗi / timeout / không trả được audio |

**Lưu ý tích hợp**

- Xử lý **đồng bộ** — văn bản dài có thể mất tới **60s**. Client đặt timeout ≥ 65s và hiển thị loading.
- Audio trong luồng lesson (SSE `tts_ready`, [§7](#7-sse-event-reference)) vẫn được server tự sinh như cũ — endpoint này dành cho nhu cầu đọc văn bản **ngoài** luồng session (vd đọc lại vocab/phrase tùy ý).

---
