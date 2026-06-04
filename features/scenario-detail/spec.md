# Feature: Scenario Detail

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.scenario-detail`
> Discord channel: **#feat-scenario-detail**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-scenario-detail; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/AISpeaking/ScenarioDetail/*` (src: IIP505)._

## Purpose
The **pre-session briefing** the user sees before the live conversation: the situation
intro, the missions, and a "quick look" at the vocabulary + phrases — narrated by the
mascot — with an auto-start countdown into the talk.

## In scope
- Loads lesson detail and steps through `situation → mission → quickLook → summary`. Each step plays section audio (remote `introAudioUrl` if http(s), else **on-device TTS fallback** of the text); the mascot lipsyncs and plays per-step gestures. (src: `ScenarioDetailViewModel.swift`)
- Summary step shows tappable vocabulary **chips** and phrases; tapping opens a detail bottom sheet (`WordDetailSheetView` / `PhraseDetailSheetView`) and plays the word/phrase audio (remote URL or TTS fallback).
- **Idle auto-start**: after the summary prompt finishes, a 5s idle threshold then a visible 5s countdown auto-starts the lesson; any drag/tap resets it.
- **`pendingScore` redirect**: if the lesson is finished-but-unscored, skips the briefing and routes straight to scoring/Summary (`onResumeScoring(conversationId)`).
- Error path: `NoLessonSheetContent` (Try Again / Back to Home); scene-phase handling stops/resumes audio on background/foreground.

## Out of scope (owned elsewhere)
- The conversation itself → `ai-speaking`. Scoring → `lesson-summary`. Lesson list/roadmap → `home` / `lesson`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /learning/lessons/{lessonId}?source=` (LP → no source; explore → `source=explore`).
- `contracts/db/schema.sql` → `LessonDetail`, `LessonScenario`, `LessonMission`, `LessonVocabulary`, `LessonPhrase`.
- `contracts/design/tokens.json` → brand ramp, glass/sheet styling.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Lesson detail loads; steps play their audio (remote URL preferred, TTS fallback when missing).
- [ ] AC2: Tapping a vocab chip / phrase opens its detail sheet and plays its audio.
- [ ] AC3: After the summary prompt, idle → 5s countdown → auto-starts the conversation; interaction resets it.
- [ ] AC4: A `pendingScore` lesson skips the briefing and routes to scoring.
- [ ] AC5: Load failure shows the No-Lesson sheet with Try Again / Back to Home.

## Open questions
- iOS 26 path uses `.glassEffect`; legacy path uses `Ios26Button` fallback — confirm both render correctly.
- "quickLook"/"summary" mascot prompts are hardcoded strings — should they be server- or config-driven?
