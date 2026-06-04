# Feature: Gamification

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.gamification`
> Discord channel: **#feat-gamification**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-gamification; every change lands via a PR you approve.
> _Body below reverse-engineered from Home/Onboarding components (src: IIP505)._

## Purpose
Lightweight progress motivation woven into other screens: a **weekly lesson target**, a
**streak badge**, and learning-path **checkpoint** bubbles. There is **no** XP/points/levels
economy in the current code.

## In scope (what actually exists)
- **Weekly target** (real, server-backed): `WeeklyTarget {goal, targetPerWeek, completedThisWeek}` derived from the user profile (`UserMapper.toWeeklyTarget` ← `GET /auth/me`). Rendered on Home by `PersonalTargetCardView`: goal, "X/Y lessons" this week, info tooltip, and a warning row when `targetPerWeek > 30`. (src: `Domain/Entities/WeeklyTarget.swift`, `Home/Components/PersonalTargetCardView.swift`)
- **Path checkpoints** (real, server-backed): `LearningPathCheckpoint {atLesson, type, message}` rendered as `CheckPoint` bubbles (3 palettes: pathProgress/quality/perDim) on both the onboarding path and the Home path. (src: `Home/Components/CheckPoint.swift`)
- **Streak badge** (UI exists, data is a **hardcoded placeholder**): `HomeHeaderView.StreakBadgeView` (flame + count). `HomeViewModel.streak = 2` is hardcoded — no streak calculation/persistence. The badge views also appear unplaced in the live header layout.

## Out of scope / absent
- No XP, points, coins, levels, leaderboards, achievements, daily-streak persistence, or rewards system. CEFR "starting point"/"target level" pills are informational, not rewards.
- Weekly-target data comes from the profile (owned by Home's data needs); paywall (pro badge) → `monetization`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /auth/me` (weekly target); learning-path/lesson responses supply checkpoints.
- `contracts/db/schema.sql` → `WeeklyTarget`, `LearningPathCheckpoint`, `LessonCheckpointType`, `Lesson.checkpoint`.
- `contracts/design/tokens.json` → `color.component.badge` (streak/pro), `color.component.learningPath` (checkpoint palettes).

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Weekly target card shows real `completedThisWeek/targetPerWeek` from the profile + the >30 warning.
- [ ] AC2: Checkpoint bubbles render at their `atLesson` positions with the right palette.
- [ ] AC3 (gap): Streak reflects a real computed value (currently hardcoded `2`).

## Open questions
- Is a real **streak** (daily/weekly) in scope, or is the badge cosmetic for now?
- Checkpoint palette is derived by array index, **ignoring** the backend `type` string (which is "currently free-form") — should it honor the server type?
- Any appetite for a fuller gamification layer (XP/levels/achievements), or keep it minimal?
