# Feature: Lesson

> **Owner (PM):** trungpt · **Status:** active · **Flag:** `feature.lesson`
> PM owns this file. The digest agent may append/adjust it from chat decisions,
> but every change lands via a PR you approve.

## Purpose
A user works through one Lesson (3 parts), has a live tutoring Session, takes the
end Quiz, gets a 6-dimension Score, and on passing **unlocks** the next lesson.

## In scope
- Render the 3-part lesson content.
- Start/stream a Session over SSE (`POST /session`, primary host).
- Submit the quiz and show the Score (`POST /quiz/{lessonId}/score`).
- Unlock + route to the next lesson on pass.

## Out of scope (owned elsewhere)
- Generating the learning path → legacy host, owned by the `path` feature.
- Auth/JWT → `AuthStore`, owned by the `auth` feature.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `/session`, `/quiz/{lessonId}/score`
- `contracts/db/schema.sql` → `sessions`, `scores`, `unlocks`
- `contracts/design/tokens.json`

## Acceptance criteria  (← THIS is the CI gate; feature can't merge to the build until green)
- [ ] AC1: Starting a session streams turns incrementally (no full-response wait).
- [ ] AC2: A passing quiz score persists a `scores` row with `passed = true`.
- [ ] AC3: On pass, an `unlocks` row is created and the UI routes to the next lesson.
- [ ] AC4: On fail, the user is offered targeted re-practice, no unlock row written.
- [ ] AC5: All colors/spacing come from `tokens.json` — no hardcoded hex in the diff.

## Open questions
- (none — list anything undecided here so the digest can resolve it from chat)
