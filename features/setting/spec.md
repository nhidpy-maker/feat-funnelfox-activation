# Feature: Setting

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.setting`
> Discord channel: **#feat-setting**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-setting; every change lands via a PR you approve.
> _New folder created by the harvest — feature exists in code but had no SoT folder.
> Body reverse-engineered from `Presentation/Main/Setting/*` (src: IIP505)._

## Purpose
The **account settings** screen — Pro-plan status, target/native language selection, and
legal links. Reached from the Report tab (not a tab of its own).

## In scope
- `ProPlanCardView` ("You're using Pro Plan") with a Go-Pro action → `paywallGate.show(.settings)`. (src: `SettingView.swift`)
- `SettingGroupView` with 4 rows: **Target Language** + **Native Language** (each shows the current value and pushes the Language picker), **Privacy Policy**, **Terms of Service** (open external URLs via `AppLinks`).
- Holds current target/native language ids and resolves display names; `selectLanguage` updates the in-memory selection used across the Report stack.

## Out of scope (owned elsewhere)
- The language picker itself → `language`. Paywall → `monetization`. The report dashboard → `report`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → none directly (network effects happen in the Language picker / paywall). External links: privacy + terms URLs (`Core/Utils/AppConstants.swift`).
- `contracts/db/schema.sql` → none (in-memory `LanguageItem` / `LanguageType`).
- `contracts/design/tokens.json` → `color.component.badge` (pro), `color.semantic`.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: The four rows render; language rows show the current selection and push the picker.
- [ ] AC2: Go-Pro opens the paywall at placement `settings`.
- [ ] AC3: Privacy / Terms open the correct external URLs.

## Open questions
- `SettingViewModel.isPro = false` and the static "You're using Pro Plan" copy are **hardcoded** — wire to the real entitlement (`monetization`)?
- Default language id `"US"` is hardcoded/in-memory (not persisted/fetched) — load from the profile?
