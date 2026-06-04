# CONFLICTS — homepage vs. production SoT

Where this material **disagrees** with the production source of truth
(`contracts/api/openapi.yaml`, `contracts/design/tokens.json`, the harvested feature specs).
Format: **Reference says X / Production says Y → PM decides.** Nothing here is a bug to fix —
it's flagged so nobody copies a reference value into a contract by mistake, and so the PM can
decide what (if anything) to promote. Compared 2026-06-04 against `contracts/api/openapi.yaml`,
`contracts/design/tokens.json`, `features/ai-speaking/spec.md`, `features/onboarding/spec.md`.

---

## A. The big one — `API_INTEGRATION.md` describes a DIFFERENT API layer

Both the reference doc and the production contract point at the **same host**
(`api-chatbot-ai-iip505.dev.aperogroup.ai`), but use a **completely different endpoint
vocabulary**. The reference looks like the **raw AI-core service** (OpenAI-Assistants + FastAPI
shaped); production looks like the **gateway/SDK layer** (`AperoServiceKitSwift`) the iOS app
actually calls. They are two layers of the same backend, not the same surface.

> Net: **do not wire `contracts/api/` from `API_INTEGRATION.md`'s paths/shapes.** But the
> *semantics* the reference documents (scoring math, dimensions, swap logic) are the best
> explanation of what production's terse contract means — see `ai-core-api.md`.

| Concern | Reference (`API_INTEGRATION.md`) | Production (`openapi.yaml`) |
|---|---|---|
| Create conversation | `POST /threads` (empty body) | `POST /conversations` `{lessonId, title, source:LP\|EXPLORE}` |
| Send a turn | `POST /threads/{id}/runs` `{assistant_id:"english_tutor", stream, metadata.lessonRef}` | `POST /learning/session/{conversationId}` `{message, audioUrl}` |
| Add user message | separate `POST /threads/{id}/messages` `{role,content}` | folded into the session-turn body (`message`); `GET /conversations/{id}/messages` is read-only transcript |
| SSE events | `thread.message.created/delta`, `thread.run.completed` (carries `metadata.lesson_turn_result`) | `stream_chunk`, `lesson_turn`, `tts_ready`, `tts_error/timeout`, `stream_end`, `error` |
| TTS | **none** — `npcLines` animation only, no audio in stream | **`tts_ready`** SSE event with `audioUrl` from CDN |
| Quiz list/detail | none — `selectedQuizIds` drives the client directly | `GET …/quizzes` + `GET …/quizzes/{quizId}` (**fetching detail STARTS the per-quiz timer**) |
| Quiz eval | `POST /v1/scoring/quiz` `{thread_id, quiz_id, user_answer}` (snake_case) | `POST /learning/session/{conversationId}/quiz-eval` `{quizId, userAnswer}` (camelCase, id in path) |
| Lesson scoring | `POST /v1/scoring/lesson` — **client uploads the full `transcript[]` + `quiz_results[]`** | `POST /learning/session/{conversationId}/score` — **no body; server already holds the transcript** |
| Overall profile | `POST /v1/scoring/overall` `{user_id, native_language}` | `POST /learning/session/overall` (no body; user from token) |
| Standalone audio scoring | `POST /v1/scoring/audio` (Gemini 2.5 Flash) | **no standalone endpoint** (pronunciation folded into session score) |
| Learning-path gen | `POST /v1/learning-path/generate` (snake_case body) | `POST /learning/onboarding` (`OnboardingRequest` schema) |
| Adaptive next lesson | `POST /v1/learning-path/next-lesson` → `{lessonDetail, swapped, swapReason}` | **no dedicated adaptive-swap endpoint** (`/learning/current-lesson`, `/learning/lessons/{id}`) |
| Timeout result key | `selectedQuizIds` (camelCase) | `selected_quiz_ids` (snake_case) |
| Error envelope | mixed: OpenAI `{error:{message,type,param,code}}` for `/threads*`; FastAPI `{detail}` for `/v1/*` | one unified `{statusCode, message, errorCode, timestamp, path, correlationId}` with `ERRxxx` codes |
| Auth headers | optional tracking headers (`app-name`/`x-api-bundleid`/`correlation-id`); **no signature** | RSA **signature trio** `x-api-signature`/`x-api-timestamp`/`x-api-bundleid` (SDK-built) |

**→ PM decides** how to treat the AI-core doc. It is *not* a wrong/legacy host like the
`web-mascot` prototype — it tracks a live backend. The realistic read is: production's contract
is the gateway the app talks to, and `API_INTEGRATION.md` is the underlying service. Keep the
reference as the **semantic explainer** behind the contract; keep the contract as the **binding
surface**.

### A.1 One thing that actually AGREES — auth login URL
Reference base `…/api` + path `/v1/auth/login` and production base `…/api/v1` + path
`/auth/login` **resolve to the same URL** (`…/api/v1/auth/login`), both with `{deviceId}` body
returning `{accessToken, refreshToken, user}`. The device-login → JWT (access+refresh),
refresh-on-`ERR108` model is **shared**. (Reference's refresh sends `{refreshToken}` in the body;
production notes the client actually sends it as `Authorization: Bearer` — same disagreement the
contract already flags.)

### A.2 Promote candidates from the AI-core doc (detail in `ai-core-api.md`)
- **Standalone pronunciation scoring** (`/v1/scoring/audio`, Gemini, returns `D1a/D1b/D1c` +
  transcription) — production has no ad-hoc equivalent. **Gap to fill** if a feature needs it.
- **Adaptive lesson-swap engine + `swapReason`** — the `<60 over 2+ lessons` / `dim <40`
  heuristic and the user-facing reason string. Production exposes lessons but not this logic.
- **The scoring semantics themselves** — `LScore = .25V+.25P+.5M`, D1=0-without-audio, the
  quiz-penalization-on-conversation-mistakes mechanic, the `lwRequired>18` pace guard. These
  explain the production score contract and are safe to fold into feature specs as *documentation*.

---

## B. Marketing brand colour: blue vs the app's indigo — **real conflict**

- **Reference says:** the website brand is a **blue ramp** — `--blue #1D9BF5`
  (`#1A90E5`/`#98D3FD`), components at `#3EA5EF`. (src: `Homepage-juan.html` `:root` L19;
  `ui_kits/components.jsx` `COLORS.primary #3EA5EF`)
- **Production says:** `tokens.json` brand is the **Tailwind indigo ramp** —
  `primary500 #6366F1` (== AccentColor), background `#FFFFFF`.
- **Nuance:** the website's blue is **not** arbitrary — it matches production's *component*
  blues (`nextLesson.title #1D94E7`, `quiz.progressActive/micIdle #3EA5EF`) and the quiz dark-navy
  stack. So the marketing site picked the app's *accent/quiz* blue as its primary brand, while the
  app's *system* brand is indigo.
- **→ PM decides** which blue/indigo is "the brand" for cross-surface consistency. **Font agrees**
  (Bricolage Grotesque on both) and the **radius scale agrees** (8/12/16/20/24) — only the brand
  hue and background (`#F1F5FD` vs `#FFFFFF`) diverge.

## C. "IELTS band" framing vs CEFR + 0–100 6-D scores — **framing conflict**

- **Reference says:** the landing page sells an **IELTS band** ("Know the band you'd actually
  score" → animated **7.5**; "Six dimensions. One combined band"). (src: `Homepage-juan.html`
  L989–1055)
- **Production says:** scoring is **CEFR levels + six 0–100 dimensions (D1–D6) + `LScore`** —
  there is no IELTS band anywhere in `contracts/` or the scoring doc.
- **→ PM decides** whether the IELTS-band marketing framing is an intentional positioning choice
  or needs to be reconciled with the actual CEFR/0–100 model before launch. (Marketing demo
  numbers `20/50/100/70/70/70` and the per-bar colours are decorative, not the product palette.)

## D. Mascot name is inconsistent across sources — **minor / informational**

- **Reference says:** the marketing page names the mascot **"Jamie"** ("Practice with Jamie").
- **Other sources:** the `web-mascot` prototype's system prompt names it **"Reed"**; the
  production specs (`ai-speaking`, `scenario-detail`, `quizz-practice`, `splash`) only ever say
  **"mascot"** — no canonical name.
- **→ PM decides** the mascot's canonical name before it ships in marketing + app + prompts.

## E. Talk-timer source — **minor**

- **Reference says:** lesson detail returns a flat **`timeTalk: 300`, `timeQuiz: 120`** per
  lesson. (src: `API_INTEGRATION.md` §11–12)
- **Production says:** the talk timer is **CEFR-scaled** client-side — `talkDurationInSec` A1/A2
  300s, B1/B2 420s, C1/C2 600s. (src: `features/ai-speaking/spec.md`)
- **→ PM decides** whether the per-lesson `timeTalk` field or the CEFR table is authoritative when
  they disagree (e.g. a B2 lesson: 300 from the field vs 420 from the table).

---

### Things that AGREE (no action)
- **Host** is the same (`api-chatbot-ai-iip505.dev.aperogroup.ai`) — and the auth login URL
  resolves identically (§A.1).
- **Device-login → JWT (access+refresh), refresh-on-error** auth model.
- **Six-dimension D1–D6 + V/P/M/L** scoring vocabulary, CEFR levels, MCQ/READ_ALOUD/
  SENTENCE_BUILD quiz types, bilingual vocab/phrase shapes — all consistent with the contract.
- **Font** Bricolage Grotesque and the **radius scale** (8/12/16/20/24) match `tokens.json`.
- The layered inset button shadow is shared between the website and the iOS `ui_kits` snapshot.
