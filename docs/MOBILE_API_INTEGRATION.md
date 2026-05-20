# Mobile API Integration Guide

> Base URL DEV: `https://api-chatbot-ai-iip505.dev.aperogroup.ai/`  
> All requests and responses are `application/json` unless noted otherwise.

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
    - [5.2 List Lessons](#52-list-lessons)
    - [5.3 Lesson Detail](#53-lesson-detail)
    - [5.4 Session (SSE Streaming)](#54-session-sse-streaming)
    - [5.5 Quiz Evaluation](#55-quiz-evaluation)
    - [5.6 Score Lesson](#56-score-lesson)
    - [5.7 Score Overall Profile](#57-score-overall-profile)
    - [5.8 Session Timeout](#58-session-timeout)
    - [5.9 Progress \& Rolling Score](#59-progress--rolling-score)
    - [5.10 Lesson Score History](#510-lesson-score-history)
  - [6. Upload (Presigned URL)](#6-upload-presigned-url)
  - [7. SSE Event Reference](#7-sse-event-reference)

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

| errorCode | HTTP | Meaning                                         | Recommended Mobile Action                        |
| --------- | ---- | ----------------------------------------------- | ------------------------------------------------ |
| `ERR15`   | 401  | Unauthorized — missing or malformed token       | Clear tokens, redirect to login                  |
| `ERR108`  | 401  | Access token expired                            | Call `POST /auth/refresh`, retry once            |
| `ERR109`  | 401  | Token invalid (signature bad, version mismatch) | Clear tokens, redirect to login                  |
| `ERR16`   | 400  | Validation failure — bad input fields           | Show field-level error to user                   |
| `ERR100`  | 400  | Bad request (generic)                           | Check request body                               |
| `ERR24`   | 404  | Resource not found                              | Show "not found" screen                          |
| `ERR111`  | 409  | Resource already exists                         | Show conflict message                            |
| `ERR107`  | 403  | Forbidden — e.g. lesson is LOCKED               | Show "locked" state                              |
| `ERR17`   | 408  | Request timeout                                 | Retry with exponential backoff                   |
| `ERR18`   | 429  | Rate limit exceeded                             | Retry after delay (respect `Retry-After` header) |
| `ERR19`   | 500  | Internal server error                           | Show generic error, report via `correlationId`   |
| `ERR20`   | 404  | Route not found                                 | Check URL / API version                          |

---

## 4. Authentication

### 4.1 Login

**No auth required.**

```
POST /auth/login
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

Send the **refresh token** in the `Authorization` header (not the access token).

```
POST /auth/refresh
Authorization: Bearer <refreshToken>
```

No request body.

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
GET /auth/me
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
POST /auth/logout
Authorization: Bearer <accessToken>
```

No request body.

**Success — HTTP 200** — `data: null`. Client must clear stored tokens immediately.

---

### Token Refresh Strategy

```
Any request → response 401 + errorCode ERR108
  ├─ Call POST /auth/refresh (with refreshToken)
  │   ├─ Success → store new accessToken + refreshToken → retry original request (once)
  │   └─ Failure (ERR108 / ERR109) → clear all tokens → redirect to login
  └─ errorCode ERR15 / ERR109 → clear all tokens → redirect to login immediately
```

---

## 5. Learning Flow

### Complete Flow Overview

```
Login → (if onboardingCompletedAt null) Onboarding
  → GET /learning/lessons          — pick a lesson
  → GET /learning/lessons/:id      — show detail (vocab, phrases, questions)
  → POST /conversations            — create conversation linked to lesson
  → POST /learning/session/:convId — stream first turn (empty body)
  → [user speaks/types]
  → POST /learning/session/:convId — send user reply
  → ... (repeat until stream_end.is_finished = true)
  → POST /session/:convId/quiz-eval — evaluate each quiz
  → POST /session/:convId/score    — finalize lesson score
  → (every 3 completions) POST /session/overall
```

---

### 5.1 Onboarding

Call once after login when `user.onboardingCompletedAt === null`.

```
POST /learning/onboarding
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

| Field                 | Type        | Required | Notes                                                                                  |
| --------------------- | ----------- | -------- | -------------------------------------------------------------------------------------- |
| `user_name`           | string      | No       | Injected into AI summary, mascot name, and conversation persona                        |
| `age`                 | int 13–99   | No       | Adjusts AI tone and topic selection                                                    |
| `current_cefr`        | enum        | **Yes**  | `A1` `A2` `B1` `B2` `C1` `C2` — floor for lesson pool filter                           |
| `target_cefr`         | enum        | No       | `A1`–`C2` — ceiling for lesson pool filter and LLM context                             |
| `specific_target`     | string ≤200 | No       | Free-text goal; used by LLM for lesson scoring and dimension priority                  |
| `topics`              | string[]    | No       | Topics user picks during onboarding                                                    |
| `deadline_weeks`      | int         | No       | Backend computes baseline pace and feasibility                                         |
| `study_days_per_week` | int 3–7     | No       | User selection; LLM suggests if omitted                                                |
| `lessons_per_week`    | int 3–21    | No       | **Source of truth** for pace (replaces per-day). UI derives "~X lessons/day" from this |
| `persona`             | string      | No       | AI mascot personality tone                                                             |
| `accent`              | string      | No       | Target accent for TTS and correction                                                   |
| `feedback_style`      | string      | No       | AI feedback tone (e.g. `"encouraging"`, `"strict"`)                                    |
| `l1_language`         | string      | No       | Native language code, default `"vi"`                                                   |

**Success — HTTP 200** — `data: null`.

Side effects:

- `User.currentLevelId` set to resolved CEFR level (from LLM assessment or `current_cefr` fallback)
- `User.onboardingCompletedAt` set to current time
- `UserLessonProgress` rows created: first 3 lessons `AVAILABLE`, rest `LOCKED`

> **Note on `currentLevel`**: The user's level is set **once** during onboarding and does NOT change automatically as the user completes lessons. It reflects the initial assessed level at time of onboarding. Use `GET /learning/progress` to see progress counts.

**Failure cases**

| Condition                    | HTTP | errorCode | Message                 |
| ---------------------------- | ---- | --------- | ----------------------- |
| Unknown `current_cefr` value | 400  | `ERR16`   | `"Unknown level: X"`    |
| Unknown `targetLanguageId`   | 400  | `ERR16`   | `"Unknown language: X"` |

> If LLM assessment fails internally, the backend falls back to `current_cefr` silently — no error returned to mobile.

---

### 5.2 List Lessons

```
GET /learning/lessons
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "lessonRef": "lesson.001",
      "missions": [
        { "id": "mission.001", "title": "Introduce yourself", "intro": null }
      ],
      "status": "AVAILABLE",
      "unlockedAt": "2026-05-18T00:00:00.000Z",
      "completedAt": null,
      "lastScore": null,
      "scenario": {
        "id": "uuid",
        "title": "Tech company HR phone screen",
        "description": "Today you are going to attend a job interview."
      },
      "context": { "id": "uuid", "name": "Job Interview" },
      "topic": { "id": "uuid", "name": "Tech Industry" }
    },
    {
      "id": "...",
      "lessonRef": "lesson.002",
      "missions": [],
      "status": "LOCKED",
      "unlockedAt": null,
      "completedAt": null,
      "lastScore": null,
      "scenario": {
        "id": "uuid",
        "title": "Salary Negotiation",
        "description": null
      },
      "context": { "id": "uuid", "name": "Job Interview" },
      "topic": { "id": "uuid", "name": "Tech Industry" }
    },
    {
      "id": "...",
      "lessonRef": "lesson.003",
      "missions": [
        {
          "id": "mission.002",
          "title": "Discuss your strengths",
          "intro": null
        }
      ],
      "status": "COMPLETED",
      "unlockedAt": "2026-05-10T00:00:00.000Z",
      "completedAt": "2026-05-15T08:30:00.000Z",
      "lastScore": {
        "overallScore": 82,
        "d1Pronunciation": 85,
        "d2Fluency": 78,
        "d3Grammar": 90,
        "d4Vocabulary": 80,
        "d5Task": 75,
        "d6Register": 88,
        "topTip": "Try reading English texts aloud for 5 minutes each day."
      },
      "scenario": {
        "id": "uuid",
        "title": "Office Small Talk",
        "description": null
      },
      "context": { "id": "uuid", "name": "Workplace" },
      "topic": { "id": "uuid", "name": "Daily Conversation" }
    }
  ]
}
```

`status` values:

- `AVAILABLE` — user can start this lesson
- `LOCKED` — not yet unlocked (complete previous lessons first)
- `COMPLETED` — already finished at least once

`lastScore` is `null` for non-completed lessons. For completed lessons it contains the most recent score summary.

**Failure cases**

| Condition                | HTTP | errorCode |
| ------------------------ | ---- | --------- |
| Onboarding not completed | 400  | `ERR100`  |

---

### 5.3 Lesson Detail

```
GET /learning/lessons/:lessonId
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": {
    "id": "uuid",
    "lessonRef": "lesson.001",
    "intro": "Today you are going to attend a job interview at a local company.",
    "timeTalk": 300,
    "timeQuiz": 150,
    "scenario": {
      "id": "uuid",
      "title": "Tech company HR phone screen",
      "description": "Today you are going to attend a job interview.",
      "backgroundImg": "https://static.apero.vn/content/uploads/test_15_e4650b8956.png"
    },
    "level": { "code": "A1", "label": "Beginner" },
    "missions": [
      {
        "id": "mission.001",
        "title": "Introduce yourself and describe your experience",
        "intro": null
      },
      { "id": "mission.002", "title": "Discuss your strengths", "intro": null }
    ],
    "vocabulary": [
      {
        "id": "uuid",
        "vocabularyDisplay": "hello",
        "wordType": "interjection",
        "definitionTarget": "a greeting when meeting someone",
        "phonetic": "həˈloʊ",
        "order": 1
      }
    ],
    "phrases": [
      { "id": "uuid", "text": "Nice to meet you", "audioUrl": null, "order": 1 }
    ],
    "questions": [
      {
        "id": "uuid",
        "type": "MCQ",
        "order": 1,
        "prompt": "What does 'hello' mean in this HR lesson?",
        "quizTime": 20,
        "payload": {
          "options": [
            "a paid position of work",
            "a greeting when meeting someone",
            "an activity done as employment",
            "a word used to identify someone"
          ],
          "correctIndex": 1
        }
      },
      {
        "id": "uuid",
        "type": "READ_ALOUD",
        "order": 2,
        "prompt": "Read this sentence aloud",
        "quizTime": 30,
        "payload": {
          "promptDisplay": "Nice to meet you, my name is Sarah.",
          "options": []
        }
      },
      {
        "id": "uuid",
        "type": "SENTENCE_BUILD",
        "order": 3,
        "prompt": "Build a sentence using these words",
        "quizTime": 40,
        "payload": {
          "word_given": ["hello", "my", "name", "is"],
          "examples": [
            "Hello, my name is John.",
            "Hello, my name is Mary.",
            "Hello, my name is David."
          ]
        }
      }
    ]
  }
}
```

**Field reference**

| Field                    | Description                                                          |
| ------------------------ | -------------------------------------------------------------------- |
| `timeTalk`               | Total seconds allocated for the conversation phase (null = no limit) |
| `timeQuiz`               | Total seconds allocated for the quiz phase (null = no limit)         |
| `scenario.backgroundImg` | URL for scenario background image (null if not configured)           |
| `questions[].quizTime`   | Seconds per individual quiz (null = no limit)                        |
| `questions[].type`       | `MCQ` / `READ_ALOUD` / `SENTENCE_BUILD`                              |
| `questions[].payload`    | Type-specific quiz data (see below)                                  |

**Quiz payload shapes by type**

`MCQ`:

```json
{ "options": ["string", ...], "correctIndex": 0 }
```

`READ_ALOUD`:

```json
{ "promptDisplay": "sentence to read aloud", "options": [] }
```

`SENTENCE_BUILD`:

```json
{ "word_given": ["word1", "word2", ...], "examples": ["example sentence 1", ...] }
```

**Failure cases**

| Condition                                    | HTTP | errorCode |
| -------------------------------------------- | ---- | --------- |
| `lessonId` not found or not assigned to user | 404  | `ERR24`   |
| Lesson status is `LOCKED`                    | 403  | `ERR107`  |

---

### 5.4 Session (SSE Streaming)

Before calling this endpoint, create a conversation:

```
POST /conversations
Authorization: Bearer <accessToken>
Content-Type: application/json

{ "lessonId": "<lessonId>" }
```

Response includes `data.id` — use this as `conversationId` for session turns.

---

**Session turn endpoint:**

```
POST /learning/session/:conversationId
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

---

**SSE wire format**

Each event is a standard SSE frame:

```
id: 1716000000000-0
event: stream_chunk
data: {"type":"stream_chunk","stepIndex":1,"operationId":"uuid","timestamp":1716000000,"data":{"chunkType":"text","content":"Nice to meet you! "}}

id: 1716000000001-0
event: lesson_turn
data: {"type":"lesson_turn","stepIndex":5,"operationId":"uuid","timestamp":1716000001,"data":{...}}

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
    "bot_text": "Nice to meet you! Can you introduce yourself and tell me about your experience?",
    "situation": "The interviewer greets the candidate and opens with a standard introduction question.",
    "npc_lines": [
      "Welcome! Please have a seat.",
      "Nice to meet you! Can you introduce yourself?"
    ],
    "correction": "Your previous sentence was grammatically correct. Well done!",
    "hint": "Try to mention your name, current role, and years of experience.",
    "display_missions": true,
    "flags": {
      "is_finished": false,
      "mission_moment": false,
      "just_completed": false
    },
    "progress": {
      "completed": 1,
      "total": 3
    },
    "selected_quiz_ids": [],
    "phase": "lesson"
  }
}
```

When the lesson conversation phase ends (`flags.is_finished: true`):

```json
{
  "type": "lesson_turn",
  "stepIndex": 12,
  "data": {
    "bot_text": "Great job! You've completed all the missions. Let's test what you've learned.",
    "situation": "The interview is wrapping up.",
    "npc_lines": ["Great job today! Let's move on to a short quiz."],
    "correction": null,
    "hint": null,
    "display_missions": false,
    "flags": {
      "is_finished": true,
      "mission_moment": false,
      "just_completed": true
    },
    "progress": {
      "completed": 3,
      "total": 3
    },
    "selected_quiz_ids": ["quiz.001", "quiz.002", "quiz.003"],
    "phase": "lesson"
  }
}
```

| Field                  | Description                                                           |
| ---------------------- | --------------------------------------------------------------------- |
| `bot_text`             | The AI's response text (always present)                               |
| `situation`            | Narrative context for the current turn                                |
| `npc_lines`            | Individual NPC dialogue lines to display sequentially                 |
| `correction`           | Feedback on the user's previous message (null on first turn)          |
| `hint`                 | Suggestion to guide the user's next response (null if not applicable) |
| `display_missions`     | Whether to show the missions panel                                    |
| `flags.is_finished`    | `true` when conversation phase ends and quiz should start             |
| `flags.mission_moment` | `true` when a mission was just triggered                              |
| `flags.just_completed` | `true` when all missions were just completed                          |
| `progress.completed`   | Number of missions completed so far                                   |
| `progress.total`       | Total number of missions in this lesson                               |
| `selected_quiz_ids`    | List of quiz refs to present — populated when `is_finished: true`     |
| `phase`                | Current phase (`"lesson"`)                                            |

---

**Event: `tts_ready`** — TTS audio ready to play

```json
{
  "type": "tts_ready",
  "stepIndex": 6,
  "data": {
    "audioUrl": "ai-core-tts/20260518/abc123.mp3"
  }
}
```

→ Play audio. **`audioUrl` is a relative S3 key** — prepend your CDN base URL before playback (e.g. `https://cdn.apero.vn/` + `ai-core-tts/20260518/abc123.mp3`).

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

→ Show text from `lesson_turn.bot_text` only. Do **not** block UX.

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
    "audioUrl": "ai-core-tts/20260518/abc123.mp3",
    "is_finished": false,
    "selected_quiz_ids": []
  }
}
```

> `text` and `audioUrl` are omitted if no bot response was generated. `audioUrl` follows the same relative S3 key format as `tts_ready` — prepend CDN base before playback.

When `is_finished: true`:

```json
{
  "type": "stream_end",
  "data": {
    "text": "Great job! Let's test what you've learned.",
    "audioUrl": "ai-core-tts/20260518/xyz789.mp3",
    "is_finished": true,
    "selected_quiz_ids": ["quiz.001", "quiz.002", "quiz.003"]
  }
}
```

→ Display quizzes from `selected_quiz_ids`. Enable the "Start Quiz" button.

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

**Failure cases (before stream opens — standard HTTP errors)**

| Condition                            | HTTP | errorCode |
| ------------------------------------ | ---- | --------- |
| Conversation not found               | 404  | `ERR24`   |
| Conversation has no lesson linked    | 400  | `ERR19`   |
| Lesson is LOCKED                     | 403  | `ERR107`  |
| Lesson has no `lessonRef` configured | 400  | `ERR19`   |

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
    updateBotTurn(parsed.data)           // bot_text, correction, hint, progress
    if parsed.data.flags.is_finished {
      prepareQuizScreen(quizIds: parsed.data.selected_quiz_ids)
    }
  case "tts_ready":
    let fullUrl = cdnBase + parsed.data.audioUrl   // prepend CDN base
    playAudio(fullUrl)
  case "tts_error", "tts_timeout":
    showTextOnly()                       // non-fatal, do not block
  case "stream_end":
    finalizeText(parsed.data.text)
    if parsed.data.is_finished {
      showQuizScreen(quizIds: parsed.data.selected_quiz_ids)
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

### 5.5 Quiz Evaluation

Call for each quiz in `selected_quiz_ids` as the user answers.

```
POST /learning/session/:conversationId/quiz-eval
Authorization: Bearer <accessToken>
```

**Request body**

```json
{
  "quiz_id": "quiz.001",
  "user_answer": 1
}
```

`user_answer` by quiz type:

| `type`           | `user_answer`                      | Example                   |
| ---------------- | ---------------------------------- | ------------------------- |
| `MCQ`            | `number` — 0-based option index    | `1`                       |
| `READ_ALOUD`     | `string` — transcribed/spoken text | `"Nice to meet you"`      |
| `SENTENCE_BUILD` | `string` — assembled sentence      | `"Hello my name is John"` |

**Success — HTTP 200**

```json
{
  "data": {
    "quiz_id": "quiz.001",
    "quiz_type": "MCQ",
    "score": 1.0,
    "feedback": "Correct! 'Hello' is a greeting used when meeting someone."
  }
}
```

| Field      | Type           | Description                                     |
| ---------- | -------------- | ----------------------------------------------- |
| `score`    | `0.0`–`1.0`    | 1.0 = fully correct, 0.0 = wrong, 0.5 = partial |
| `feedback` | string \| null | Explanation or correction from AI               |

**Failure cases**

| Condition                         | HTTP | errorCode |
| --------------------------------- | ---- | --------- |
| Conversation not found            | 404  | `ERR24`   |
| Quiz ref not found in this lesson | 404  | `ERR24`   |

---

### 5.6 Score Lesson

Call **once** after all quiz evaluations are done. No request body.

```
POST /learning/session/:conversationId/score
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": {
    "lesson_score": {
      "scores": {
        "L_score": 82
      },
      "dims": {
        "D1": { "score": 0.85, "label": "Pronunciation" },
        "D2": { "score": 0.78, "label": "Fluency" },
        "D3": { "score": 0.9, "label": "Grammar" },
        "D4": { "score": 0.8, "label": "Vocabulary" },
        "D5": { "score": 0.75, "label": "Task Completion" },
        "D6": { "score": 0.88, "label": "Register / Appropriateness" }
      },
      "vocab_scores": {
        "vocab.001": 1.0,
        "vocab.002": 0.5,
        "vocab.003": 0.0
      },
      "phrase_scores": {
        "phrase.001": 1.0,
        "phrase.002": 0.5
      },
      "mission_scores": {
        "mission.001": 1.0,
        "mission.002": 1.0
      },
      "weakest_sub_dim": "D2.pace",
      "summary": [
        "Good pronunciation and grammar.",
        "Work on speaking fluency and reducing hesitation."
      ],
      "toptip": "Try reading English texts aloud for 5 minutes each day to improve fluency."
    }
  }
}
```

**Side effects (backend)**

- `LessonScore` record saved
- Lesson status updated to `COMPLETED`
- Next lesson unlocked: `LOCKED → AVAILABLE`

**Failure cases**

| Condition                  | HTTP | errorCode |
| -------------------------- | ---- | --------- |
| Conversation not found     | 404  | `ERR24`   |
| Conversation has no lesson | 400  | `ERR19`   |
| Lesson is LOCKED           | 403  | `ERR107`  |

---

### 5.7 Score Overall Profile

Call every **3 completed lessons** to refresh the user's overall language profile. No request body.

```
POST /learning/session/overall
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": {
    "overall_profile": {
      "estimated_cefr": "A2",
      "D1": 0.82,
      "D2": 0.75,
      "D3": 0.88,
      "D4": 0.79,
      "D5": 0.77,
      "D6": 0.85,
      "strengths": ["Grammar", "Register"],
      "weaknesses": ["Fluency"]
    }
  }
}
```

**Failure cases**

| Condition         | HTTP | errorCode |
| ----------------- | ---- | --------- |
| Not authenticated | 401  | `ERR15`   |

---

### 5.8 Session Timeout

Call when the client-side timer expires for a lesson or quiz phase.

```
POST /learning/session/:conversationId/timeout
Authorization: Bearer <accessToken>
```

**Request body**

```json
{ "type": "lesson" }
```

`type`: `"lesson"` | `"quiz"`

**Success — HTTP 200**

```json
{
  "data": {
    "selected_quiz_ids": ["quiz.001", "quiz.002", "quiz.003"]
  }
}
```

→ Proceed to quiz evaluation using the returned `selected_quiz_ids`.

**Failure cases**

| Condition            | HTTP | errorCode |
| -------------------- | ---- | --------- |
| Invalid `type` value | 400  | `ERR16`   |

---

### 5.9 Progress & Rolling Score

**Overall lesson progress**

```
GET /learning/progress
Authorization: Bearer <accessToken>
```

**Success — HTTP 200**

```json
{
  "data": {
    "totalLessons": 30,
    "completedLessons": 5,
    "availableLessons": 3,
    "lockedLessons": 22,
    "progressPercent": 17,
    "currentLevel": { "code": "A1", "label": "Beginner" }
  }
}
```

> `currentLevel` reflects the user's CEFR level as assessed at onboarding. It is set once and does not change automatically as lessons are completed.

---

**Rolling score (date range)**

```
GET /learning/rolling-score?startDate=2026-05-01&endDate=2026-05-18
Authorization: Bearer <accessToken>
```

`startDate` / `endDate` format: `YYYY-MM-DD` (both inclusive).

**Success — HTTP 200 (enough sessions: ≥ 3)**

```json
{
  "data": {
    "computedAt": "2026-05-01T00:00:00.000Z",
    "sessionCount": 5,
    "overallScore": 82,
    "d1PronunciationScore": 85,
    "d2FluencyScore": 78,
    "d3GrammarScore": 90,
    "d4VocabularyScore": 81,
    "d5TaskScore": 77,
    "d6RegisterScore": 87,
    "d1PronunciationFocus": "D1.vowel_sounds",
    "d2FluencyFocus": "D2.pace",
    "d3GrammarFocus": null,
    "d4VocabularyFocus": null,
    "d5TaskFocus": null,
    "d6RegisterFocus": null
  }
}
```

**Success — HTTP 200 (insufficient sessions: < 3)**

```json
{
  "data": {
    "computedAt": "2026-05-01T00:00:00.000Z",
    "sessionCount": 1,
    "overallScore": null,
    "d1PronunciationScore": null,
    "d2FluencyScore": null,
    "d3GrammarScore": null,
    "d4VocabularyScore": null,
    "d5TaskScore": null,
    "d6RegisterScore": null,
    "d1PronunciationFocus": null,
    "d2FluencyFocus": null,
    "d3GrammarFocus": null,
    "d4VocabularyFocus": null,
    "d5TaskFocus": null,
    "d6RegisterFocus": null
  }
}
```

| Field                                    | Description                                             |
| ---------------------------------------- | ------------------------------------------------------- |
| `computedAt`                             | Start of the queried date range (ISO 8601)              |
| `sessionCount`                           | Number of scored lessons in the date range              |
| `overallScore`                           | Average overall score 0–100, or `null` if < 3 sessions  |
| `d1PronunciationScore`–`d6RegisterScore` | Per-dimension averages 0–100, or `null` if < 3 sessions |
| `d1PronunciationFocus`–`d6RegisterFocus` | Most-common weak sub-dimension string, or `null`        |

> All score fields return `null` when `sessionCount < 3`. Display a "not enough data" message rather than zeros in this case.

**Failure cases**

| Condition               | HTTP | errorCode |
| ----------------------- | ---- | --------- |
| Invalid date format     | 400  | `ERR100`  |
| `startDate` ≥ `endDate` | 400  | `ERR100`  |

---

### 5.10 Lesson Score History

```
GET /learning/lessons/:lessonId/scores
Authorization: Bearer <accessToken>
```

**Success — HTTP 200** — newest first

```json
{
  "data": [
    {
      "id": "uuid",
      "overallScore": 82,
      "d1Pronunciation": 85,
      "d2Fluency": 78,
      "d3Grammar": 90,
      "d4Vocabulary": 80,
      "d5Task": 75,
      "d6Register": 88,
      "wordCorrect": 4,
      "wordTotal": 5,
      "phraseCorrect": 2,
      "phraseTotal": 3,
      "missionCompleted": 2,
      "missionTotal": 3,
      "summary": ["Good pronunciation", "Work on fluency"],
      "topTip": "Try reading aloud daily.",
      "createdAt": "2026-05-18T10:00:00.000Z"
    }
  ]
}
```

---

## 6. Upload (Presigned URL)

Get a presigned S3 URL to upload a file directly from the device — no auth required.

```
GET /upload/presigned-url?fileName=audio.mp3&contentType=audio%2Fmpeg
```

| Query param   | Required | Example          |
| ------------- | -------- | ---------------- |
| `fileName`    | Yes      | `audio.mp3`      |
| `contentType` | Yes      | `audio/mpeg`     |
| `size`        | No       | `204800` (bytes) |

**Success — HTTP 200**

```json
{
  "data": {
    "url": "https://s3.amazonaws.com/bucket/uploads/audio.mp3?X-Amz-Signature=...",
    "key": "uploads/audio.mp3",
    "expiresIn": 3600
  }
}
```

**Upload flow**

```
1. GET /upload/presigned-url?fileName=recording.mp3&contentType=audio%2Fmpeg
   → receive { url, key }

2. PUT <url>
   Content-Type: audio/mpeg
   Body: <raw binary audio data>
   → HTTP 200 (direct S3 response, no backend involved)

3. Use <key> as audioUrl when sending session turns:
   POST /learning/session/:convId
   { "message": "Hello", "audioUrl": "uploads/recording.mp3" }
```

**Failure cases**

| Condition             | HTTP | errorCode |
| --------------------- | ---- | --------- |
| `fileName` missing    | 400  | `ERR16`   |
| `contentType` missing | 400  | `ERR16`   |

---

## 7. SSE Event Reference

Full event type list for `/learning/session/:conversationId`:

| Event type     | Trigger                | Key `data` fields                                                                                                                                                                                    | Fatal?                     |
| -------------- | ---------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------- |
| `stream_chunk` | AI text chunk arriving | `chunkType: "text"`, `content: string`                                                                                                                                                               | No                         |
| `lesson_turn`  | AI turn complete       | `bot_text`, `situation`, `npc_lines[]`, `correction`, `hint`, `display_missions`, `flags{is_finished, mission_moment, just_completed}`, `progress{completed, total}`, `selected_quiz_ids[]`, `phase` | No                         |
| `tts_ready`    | TTS audio synthesized  | `audioUrl: string` (relative S3 key — prepend CDN base)                                                                                                                                              | No                         |
| `tts_error`    | TTS synthesis failed   | `code: "TTS_FAILED"`, `reason`, `retryable: true`                                                                                                                                                    | **No** — fall back to text |
| `tts_timeout`  | TTS request timed out  | `code: "TIMEOUT"`, `reason`, `retryable: true`                                                                                                                                                       | **No** — fall back to text |
| `stream_end`   | Turn fully done        | `text?`, `audioUrl?` (relative S3 key), `is_finished`, `selected_quiz_ids[]`                                                                                                                         | No                         |
| `error`        | Fatal error            | `message: string`                                                                                                                                                                                    | **Yes** — close stream     |

> `tts_error` and `tts_timeout` are **non-fatal**. The text is always available in `lesson_turn.bot_text` and `stream_end.text`. Never block the user waiting for audio.
>
> `audioUrl` in `tts_ready` and `stream_end` is a **relative S3 key** (e.g. `ai-core-tts/20260518/abc123.mp3`). Prepend your CDN base URL before use.
