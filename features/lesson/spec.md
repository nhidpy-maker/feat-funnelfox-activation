# Feature: Lesson

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.lesson`
> PM owns this file. The digest agent may append/adjust it from chat decisions,
> but every change lands via a PR you approve.
> _Reframed from the worked example to match the real code (src: IIP505). It is the
> shared **lesson-content domain** behind Home, Scenario Detail, AI Speaking, Quiz, Summary._

## Purpose
A **Lesson** is one unit of learning content the user works through: a scenario with
missions, vocabulary, phrases, and an end quiz. This feature owns the lesson **data domain**
— fetching the lesson list (roadmap), lesson detail, statuses/unlock state, and score
history — that the user-facing screens render. A lesson is `AVAILABLE` → played (talk + quiz)
→ scored → the next lesson becomes available (unlock is **server-driven** via `LessonStatus`).

## In scope
- Fetch the paginated **lesson list** for the current learning path (`fetchLessons`, page 1 / limit 50). (src: `Data/Repositories/LessonRepositoryImpl.swift`)
- Fetch **lesson detail** by id, with a `source` (LP → no param; `.explore` → `source=explore` to bypass the LP lock). (src: same)
- Surface `LessonStatus` (`AVAILABLE`/`UPCOMING`/`LOCKED`/`COMPLETED`), `lastScore`, and `pendingScore` (finished-but-unscored) so screens route correctly.
- (Documented, not yet wired) lesson stats / score history endpoints.

## Out of scope (owned elsewhere)
- Rendering the roadmap → `home`. Briefing → `scenario-detail`. Live talk → `ai-speaking`. Quiz → `quizz-practice`. Scoring/summary → `lesson-summary`. Learning-path generation → `onboarding`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /learning/lessons`, `GET /learning/lessons/{id}`; (doc-only: `/learning/lesson-stats`, `/learning/lessons/{id}/scores`, `/learning/current-lesson`).
- `contracts/db/schema.sql` → `Lesson`, `LessonDetail`, `LessonStatus`, `LessonScore`, `LessonMission`, `LessonScenario`, `LessonVocabulary`, `LessonPhrase`, `LessonQuestion`, `CEFRLevel`, `ConversationSource`.
- `contracts/design/tokens.json`.

## Acceptance criteria  (← THIS is the CI gate)
- [ ] AC1: Lesson list loads and maps each item's `status` + `lastScore` correctly.
- [ ] AC2: Lesson detail loads for LP (no source param) and Explore (`source=explore`, bypasses lock).
- [ ] AC3: `pendingScore == true` is surfaced so callers route to scoring instead of replaying.
- [ ] AC4: A `LOCKED`/`UPCOMING` lesson is not playable (403 ERR107 handled).
- [ ] AC5: No hardcoded design values in the diff.

## Open questions
- Unlock is server-driven (no client `unlocks` table — this is a mobile app, no local DB). Confirm there's no client-side unlock logic to add.
- `lesson-stats` vs `/progress` path discrepancy in the docs — which is canonical?
- Score history endpoint isn't wired client-side yet — needed for v1?
