# Feature: Quiz Practice

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.quizz-practice`
> Discord channel: **#feat-quizz-practice**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-quizz-practice; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/AISpeaking/Quiz/*` (src: IIP505)._

## Purpose
The **post-conversation quiz**: the mascot reads an intro, then the user answers a sequence
of LLM-selected questions (multiple-choice, read-aloud, sentence-build) one at a time under
a per-question timer, with local + server evaluation. Feeds into the score.

## In scope
- Phase machine `idle → intro (mascot TTS) → loading → question → finished` (or `failed`). Fetches the quiz ID list, then loads each question detail in order. (src: `QuizViewModel.swift`)
- Three question types:
  - **MCQ** — graded locally from `payload.correctIndex`, reveals correct/incorrect, still records the answer to the server (fire-and-forget).
  - **READ_ALOUD / SENTENCE_BUILD** — free text via held-mic STT, submitted for AI evaluation; answer state `.submitted` shows neutral feedback (does NOT reveal right/wrong).
- Per-question **countdown timer** (`quizTime`); timeout auto-submits (MCQ → incorrect via sentinel index -1; free-text → current transcript even if empty). Auto-advance 3s between questions; auto-finish after the last.
- Mascot reads each prompt via TTS; replay button; barge-in stops audio when the mic is pressed. Empty quiz list → skips to `finished`. `ERR111` treated as `alreadyAnswered` (idempotent).

## Out of scope (owned elsewhere)
- The live conversation → `ai-speaking`. Final scoring/summary → `lesson-summary` (navigates there via `onFinished`). STT recording infra → `Core/Speech`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /learning/session/{conversationId}/quizzes`, `GET …/quizzes/{quizId}` (starts the timer), `POST …/quiz-eval`.
- `contracts/db/schema.sql` → `LessonQuestion`, `LessonQuestionType`, `LessonQuizPayload`, `QuizAnswer`, `QuizEvaluation`, `QuizEvaluationError`.
- `contracts/design/tokens.json` → `color.component.quiz` (progress, correct/incorrect, mic, dark background).

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Quiz list loads; questions presented one at a time in order with a progress bar.
- [ ] AC2: MCQ reveals correctness locally and still records the answer to the server.
- [ ] AC3: READ_ALOUD/SENTENCE_BUILD submit the spoken text for AI eval and show neutral feedback.
- [ ] AC4: Per-question timeout auto-submits; auto-advances after 3s; finishes after the last question.
- [ ] AC5: Empty quiz list completes without error; `ERR111` is handled as already-answered.

## Open questions
- Question audio is **on-device TTS only**; code notes "switch to `.remote(url)` when SDK ships audio URL" — track that.
- Intro text is hardcoded — server- or config-driven?
