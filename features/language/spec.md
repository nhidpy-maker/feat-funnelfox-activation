# Feature: Language

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.language`
> Discord channel: **#feat-language**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-language; every change lands via a PR you approve.
> _New folder created by the harvest. Body reverse-engineered from
> `Presentation/Main/Language/*` (src: IIP505)._

## Purpose
A **searchable picker** to choose the Target or Native language, and persist the
**native-language** choice to the user profile. Pushed from Setting.

## In scope
- Renders a filterable list (`LanguageSearchBar` + diacritic-insensitive match) of either target or native languages, by `LanguageType`. (src: `LanguageSettingViewModel.swift`)
- Selecting a row confirms immediately: if changed AND type is `.native`, persists via the profile update API (`nativeLocale` only); on success propagates the selection back to `SettingViewModel` and pops. Unchanged or **target-side** selections skip the API.
- Loading overlay during save; error alert on failure; "No results" empty state; keyboard-height handling.

## Out of scope (owned elsewhere)
- The settings screen that launches it → `setting`. Onboarding language choice → `onboarding`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → `PATCH /auth/me` (sends `nativeLocale`; allowed set is the broader `NativeLocale` enum, not `L1Language`). Target language never calls the API in v1.
- `contracts/db/schema.sql` → `User` (`nativeLocale`); in-memory `LanguageItem` / `LanguageType`.
- `contracts/design/tokens.json` → `color.semantic`, brand ramp.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: List filters by query (diacritic-insensitive); "No results" empty state when nothing matches.
- [ ] AC2: Selecting a changed **native** language calls `PATCH /auth/me` with `nativeLocale`, shows the loading overlay, and on success propagates + pops.
- [ ] AC3: Target-language selection (v1 = English only) does **not** call the API.
- [ ] AC4: API failure shows the error alert and keeps the screen.

## Open questions
- V1 ships **English-only** target languages (`confirmSelection` short-circuits for `.target`). When do other target languages open up?
- `Language/Components/Target*` files are the target-modify UI reused by Report's `TargetModifyBottomSheet` — keep them under this feature or move to `report`?
