# Feature: Explore

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.explore`
> Discord channel: **#feat-explore**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-explore; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/Explore/*` (src: IIP505)._

## Purpose
Browse practice conversations organized by life **context** (Work, Travel, …) → **topic**
→ **scenario**, and start a lesson **outside** the locked linear learning path (free-choice
practice). The second of the three tabs.

## In scope
- Loads all contexts, then fetches each context's topics in parallel (`withThrowingTaskGroup`). (src: `ExploreViewModel.swift`)
- Horizontal **context carousel** (`ContextConversationCarousel`) with scroll scale/opacity transitions + page indicator; selecting a context reveals an expandable **topic list** (`ConversationTopicList` → topic rows → scenario rows with L-shaped connectors).
- Tapping a scenario picks a `lessonId` (recommended first, else first available) and starts the lesson via `onStartLesson`, **gated behind** `paywallGate.show(.lessonExploreClick)` — proceeds only if premium. Scenarios with no `lessonId` are inert.
- Threads the downstream flow with **`source: .explore`** so the backend bypasses the learning-path unlock check.

## Out of scope (owned elsewhere)
- The lesson flow it launches (ScenarioDetail → Speaking → Quiz → Summary) → those features.
- Paywall UI → `monetization`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /explore/contexts`, `GET /explore/contexts/{id}/topics`, `POST /explore/scenarios/{id}/reset`; downstream `GET /learning/lessons/{id}?source=explore` + `POST /conversations` (`source=EXPLORE`).
- `contracts/db/schema.sql` → `ExploreContext`, `ExploreTopic`, `ExploreScenario`, `ExploreAvailableLesson`, `CEFRLevel`.
- `contracts/design/tokens.json` → brand ramp; per-context theming colors.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Contexts load; each context's topics/scenarios load (in parallel) and render in the carousel + topic list.
- [ ] AC2: Tapping a scenario opens the paywall at `lesson_explore_click`; on premium, starts the chosen lesson with `source=explore`.
- [ ] AC3: A scenario with no available lesson is non-tappable.

## Open questions
- Context branding (`contextTheme(for:)`) is **hardcoded by name** (Work/Finance/…) with API-thumbnail fallback. Move theming into the design contract or API?
- `ExploreCoordinatorView` flagged `?source=explore` as pending an SDK update — confirm it landed.
