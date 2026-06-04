# Feature: Onboarding

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.onboarding`
> Discord channel: **#feat-onboarding**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-onboarding; every change lands via a PR you approve.
> _Body below reverse-engineered from the `Onboarding/` module (src: IIP505)._

## Purpose
A **config-driven, A/B-bucketed** onboarding: a remotely-configurable sequence of
story/question/paywall screens ("Block A"), then a finalize block ("Block B") that submits
the user's profile and renders the AI-generated **learning path**. Runs once before the
main app (App stage `onboarding`).

## In scope
- **Bootstrap**: loads remote config (`RemoteConfigStore`, with bundled-JSON fallback) + finalize config in parallel. `FlowBucketer` deterministically assigns a flow by `SHA256(anonId+flowIds) % 100` weighted across flows, sticky in UserDefaults, with a `fallbackFlowId`. (src: `OnboardingRoot.swift`, `FlowBucketer.swift`)
- **Engine (Block A)**: walks enabled screens (story / question / paywall). Paywall screens skipped if premium. Resume support (saves screenId; restores if the flow matches). Per-screen analytics (view/exit/background/kill via `HardDropTracker`, `OnboardingAnalytics`). DEBUG `-OBStartScreen` arg.
- **Question renderers**: text, single-select list (searchable), single-select cards, grid tiles (incl. multi-select with `max_selections`, e.g. pick 3 topics). Answers stored in `OnboardingUserProfile`.
- **Finalize (Block B)**: summary → submit (loading, min 8s) → learning-path screen. Submission races response / network-disconnect / timeout; retry on failure. Maps profile field keys → `OnboardingSubmission` (age-range → midpoint, goal-timeline → deadlineWeeks with "help"=999 sentinel, ai-attitude → persona, etc.). (src: `OnboardingUserProfile+Submission.swift`, `Finalize/*`)

## Out of scope (owned elsewhere)
- Paywall presentation → `monetization` (via `PaywallGate`). Learning-path generation → server. The post-onboarding home roadmap → `home`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `POST /learning/onboarding` (auth) — and the no-auth `POST /learning/onboarding/funnelfox` for the web-funnel variant. Remote config drives the screen sequence.
- `contracts/db/schema.sql` → `OnboardingSubmission`, `LearningPath` (+ `LearningPathLesson`/`Checkpoint`/`LessonDetail`), `CEFRLevel`, `UserOnboardingData`.
- `contracts/design/tokens.json`.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Flow bucketing is deterministic + sticky for a given anonId; falls back to `fallbackFlowId` on bad config.
- [ ] AC2: Each question type renders + records its answer; multi-select respects `max_selections`.
- [ ] AC3: Paywall screens are skipped when the user is already premium.
- [ ] AC4: Submission shows ≥8s loading, handles response/timeout/disconnect, and supports retry.
- [ ] AC5: On success the learning-path screen renders and onboarding is marked complete.

## Open questions
- `studyDaysPerWeek` / `lessonsPerWeek` / `accent` are always sent nil — intended for v1?
- A hardcoded default-paywall config JSON (TODO) lives in the engine — replace with remote config?
- FunnelFox/Stripe sync (`/subscriptions/stripe/register`) is doc-only / web-side — is any app-side claim flow needed?
