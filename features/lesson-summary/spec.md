# Feature: Lesson Summary

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.lesson-summary`
> Discord channel: **#feat-lesson-summary**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-lesson-summary; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/AISpeaking/Summary/*` (src: IIP505)._

## Purpose
The **post-quiz score report**: overall score, the 6-dimension skill bars, corrected
words/phrases, mission checklist, top mistakes, a weakest-skill badge, and a next-lesson CTA.
This is where the lesson's score is finalized server-side.

## In scope
- Calls **scoring** on appear with retry (1 attempt + 2 retries, 2s/4s backoff). On failure it **stays on Loading with a "Thử lại đánh giá" (retry) screen** — it never shows a zero-score summary (the QUIZ-06 gate via `hasScore`). (src: `SummaryViewModel.swift`)
- Maps `SessionScore` → UI: overall score; 6 dims (Pronunciation/Fluency/Grammar/Vocabulary/Task/Register, hidden if all zero — "partial summary fallback"); vocab/phrase/mission counters + per-item lists (correct if score ≥ 0.5); top mistakes; weakest sub-dim/dim badge; lesson info; next lesson.
- "Next lesson" CTA vs "You've completed the path" (when `nextLessonId == nil`) → either starts the next lesson or returns home.
- Reconnecting indicator ("Đang kết nối..."); error toast.

## Out of scope (owned elsewhere)
- Score computation → server-side. Navigation wiring → `HomeCoordinatorView` (Home). The quiz that precedes it → `quizz-practice`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `POST /learning/session/{conversationId}/score` (returns the full 6-D score + nextLesson).
- `contracts/db/schema.sql` → `SessionScore`, `SessionScoreMistake`, `SessionScoreLessonInfo`, `SessionScoreNextLesson`.
- `contracts/design/tokens.json` → `color.component.summary`, brand ramp.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Scoring is attempted with retry; on persistent failure the user sees the retry screen, **never** a 0-score summary.
- [ ] AC2: Score maps to 6 dims, counters, item lists, top mistakes, weakest-skill badge.
- [ ] AC3: All-zero dims trigger the partial-summary fallback (dims hidden).
- [ ] AC4: With a next lesson → "Start next lesson" CTA; without → "completed the path" + back-to-home.

## Open questions
- Mixed VN/EN copy in loading/error states — standardize per locale?
- Mock `SkillProgress.mockSkills` etc. are DEBUG/Preview-only — confirm they can't leak to release.
