# Feature: AI Speaking

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.ai-speaking`
> Discord channel: **#feat-ai-speaking**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-ai-speaking; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/AISpeaking/Speaking/*` (src: IIP505)._

## Purpose
The **live, voice-driven roleplay** at the heart of a lesson: the user holds a mic to speak
to an AI **mascot**, sees their live transcript and the mascot's streamed reply (text + TTS),
and works toward the lesson's "missions" until the talk timer runs out or the server ends
the session. Then it hands off to the Quiz.

## In scope
- Creates a conversation, streams an **opening mascot turn**, then streams user turns over **SSE**. Live on-device STT during recording; commits transcript + uploaded audio per turn. (src: `SpeakingViewModel.swift`, `Components/States/*`)
- **Press-and-hold mic** rules: <1s → "too short" toast (ignored); ≥1s counts a hold ("Hold to talk" label hidden after 10 holds); 30s max auto-releases; barge-in interrupts mascot TTS.
- Per-turn audio upload is **best-effort** with exponential backoff (1s/2s/4s, 3 retries); on failure falls back to a text-only turn.
- Mission banners/toasts driven by SSE flags (`missionMoment`, `completedMissions`); idle-hint system (up to 3 follow-up hints; 5s idle / 10s fade / 15s cooldown).
- Countdown **talk timer** sized by CEFR (`talkDurationInSec`: A1/A2 300s, B1/B2 420s, C1/C2 600s); pauses while the mascot speaks; on timeout polls lesson detail up to 3× for quiz IDs, then navigates to Quiz.
- Exit-confirmation sheet ("Leaving already?" → Keep going / Leave anyway).

## Out of scope (owned elsewhere)
- Lesson briefing → `scenario-detail`. Quiz → `quizz-practice`. Scoring/summary → `lesson-summary` (it calls `scoreLesson`, not this feature).
- STT/TTS engines + 3D mascot/lipsync live in `Core/Speech`, `Core/Audio`, `Core/MascotModel` (shared infra, not feature-owned).

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `POST /conversations`, `POST /learning/session/{conversationId}` (SSE), `GET /upload/presigned-url` (audio), `GET /learning/lessons/{id}` (re-fetch for quiz IDs on timeout).
- `contracts/db/schema.sql` → `LessonDetail`, `CEFRLevel`, `SpeakingSessionEvent`, `RecordingOutput`, `SpeakingTranscript`, `ConversationSource`.
- `contracts/design/tokens.json` → `color.component.quiz` (mic/active colors), brand ramp.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Opening turn streams incrementally (text chunks → turn complete → TTS), no full-response wait.
- [ ] AC2: Hold <1s is ignored with a toast; ≥1s records; 30s auto-releases.
- [ ] AC3: Audio-upload failure degrades to a text-only turn (no crash, no lost turn).
- [ ] AC4: Talk timer matches the lesson CEFR; on expiry the user is taken to the Quiz with the server-selected quiz IDs.
- [ ] AC5: SSE `error` event closes the stream gracefully with an error surface.

## Open questions
- TODOs in code: 3/3-missions early-end (AC11.2), partial-mission "Keep going" banner (AC8.5), 3×-ASR-fail extra toast (AC7.4) — ship in v1?
- `HintManager.isAutoHintEnabled` marked "set via remote config" — wire to remote config?
- `SessionManager.saveSession(...)` / `RecordingUseCaseImpl.saveSession(...)` are empty stubs — is local session persistence required?
