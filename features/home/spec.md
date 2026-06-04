# Feature: Home

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.home`
> Discord channel: **#feat-home**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-home; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/Home/*` (src: IIP505)._

## Purpose
The learner's adaptive **learning-path home** — the default tab. Shows the serpentine
sequence of lessons toward the user's target, weekly-target progress, and is the entry
point into the speaking-lesson flow (ScenarioDetail → Speaking → Quiz → Summary).

## In scope
- Loads the lesson list and renders an animated serpentine path (`LearningPathView`) with per-node state: `completed` (good/medium/bad by score: ≥80 good, ≥60 medium, else bad), `current`, `locked`. (src: `Home/Components/LearningPathView.swift`)
- Tapping the **current** node fetches lesson detail to read `pendingScore`, then routes to either resume-scoring (→ Summary) or a new lesson (→ ScenarioDetail). Double-tap guarded via `isResolvingLesson`. (src: `HomeViewModel.swift`)
- Tapping a **locked** node triggers `paywallGate.show(.lessonHomeClick)`; **completed** nodes are inert.
- Header with streak + Pro badge; weekly-target card (`PersonalTargetCardView`) showing the goal + `completedThisWeek / targetPerWeek`, with an over-target warning when `targetPerWeek > 30`.
- "Personalizing for you" banner → "Adaptive Learning Path" explainer bottom sheet.
- "Jump to current" floating button (scroll-to via `ScrollViewReader`).
- Reloads lessons + weekly target whenever the Home router path returns to empty.

## Out of scope (owned elsewhere)
- The speaking-lesson screens it pushes → owned by `scenario-detail`, `ai-speaking`, `quizz-practice`, `lesson-summary`.
- Paywall UI → `monetization`. Streak/weekly-target data semantics → `gamification`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /learning/lessons` (list), `GET /learning/lessons/{id}` (detail, to read `pendingScore`), `GET /auth/me` (weekly target is **derived** from the profile).
- `contracts/db/schema.sql` → `Lesson`, `LessonStatus`, `LessonScore`, `LessonCheckpoint`, `WeeklyTarget`.
- `contracts/design/tokens.json` → `color.component.learningPath`, `color.component.badge`, brand ramp.

## Acceptance criteria  (← đây là cổng CI; feature không merge vào build tới khi xanh)
- [ ] AC1: Path renders nodes in `completed`/`current`/`locked` states matching lesson status + score thresholds.
- [ ] AC2: Tapping the current node with `pendingScore == true` routes to Summary (scoring); otherwise to ScenarioDetail.
- [ ] AC3: Tapping a locked node opens the paywall at placement `lesson_home_click`.
- [ ] AC4: Weekly-target card shows `completedThisWeek/targetPerWeek` and the >30 warning row.
- [ ] AC5: Returning to Home reloads lessons + weekly target.

## Open questions
- `streak` and `isPro` are **hardcoded placeholders** in `HomeViewModel` (`streak = 2`, `isPro = true`) — wire to real data? (→ gamification / monetization)
- Several `Home/Components/*SheetContent.swift` and `LearningPathAnimationDemo.swift` are dead/unused — keep or delete?
