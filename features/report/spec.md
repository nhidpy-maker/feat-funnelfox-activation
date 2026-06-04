# Feature: Report

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.report`
> Discord channel: **#feat-report**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-report; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Main/Report/*` (src: IIP505)._

## Purpose
The learner **dashboard** (third tab) — overall L-Score, target/profile summary, per-skill
breakdown, and two time-series charts (quality score + weekly learning time). Also the
entry point to Settings and Language.

## In scope
- Loads dashboard overview + current user in parallel; computes `lScore`, the `CardType` (starter/active/behind/offPace from dashboard status), and the six `SkillProgress` dims (D1–D6). (src: `ReportViewModel.swift`)
- `ProfileSummary`: avatar, display name, score ring; `TargetCardView` (onboarding target / CEFR / duration). Editing the target opens `TargetModifyBottomSheet` → **re-target gated behind** `paywallGate.show(.retargetReportClick)` (premium only).
- `LearningCardView` status banner → `paywallGate.show(.bannerReportClick)`.
- Two independent charts, each with its own period state (This week / This month) and lifecycle (`QualityChartHolder`, `WeeklyChartHolder`): period dropdown, skeleton loading, error + retry.
- Settings entry via the leading nav button (pushes Setting within the Report stack).

## Out of scope (owned elsewhere)
- Settings & Language screens (pushed within this stack) → `setting`, `language`.
- Paywall UI → `monetization`. Score computation → server-side.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `GET /learning/dashboard?days&period` (called 3× — overview + per chart), `GET /auth/me`; re-target is implemented via `POST /learning/onboarding` (re-onboarding), then re-fetch `/auth/me`.
- `contracts/db/schema.sql` → `Dashboard`, `DashboardLearningTime`, `DashboardOverallScore`, `DashboardPeriod`, `User`, `CardType`, `LearningStatus`.
- `contracts/design/tokens.json` → chart colors, brand ramp, `color.semantic`.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Dashboard loads overall L-Score + 6 skill dims; skeleton + retry on failure.
- [ ] AC2: Each chart has independent week/month period switching with its own load/error state.
- [ ] AC3: Editing the target opens the paywall at `retarget_report_click`; on premium, submits re-target and refreshes the profile.
- [ ] AC4: The status banner opens the paywall at `banner_report_click`.

## Open questions
- Charts fall back to `.preview` **mock** data on empty API responses — should empty render a true empty-state instead?
- `targetCEFR` fixed to English in v1; `deadlineWeeks` UI works in months internally (`/4`, `*4`). Confirm intended.
- Avatar edit + score tooltip handlers are empty stubs — in scope for v1?
