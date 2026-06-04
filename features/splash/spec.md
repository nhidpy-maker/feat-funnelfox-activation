# Feature: Splash

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.splash`
> Discord channel: **#feat-splash**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-splash; every change lands via a PR you approve.
> _New folder created by the harvest. Body reverse-engineered from
> `Presentation/Splash/SplashView.swift` + `Main/Navigation/AppCoordinator.swift` (src: IIP505)._

## Purpose
The branded **launch screen** shown while the app silently authenticates and decides
whether to route to Onboarding or the main tabs. The app's first stage (`AppCoordinator.Stage.splash`).

## In scope
- Presentational only: blue background, "Mascot" hero image (with a programmatic SF-Symbol fallback if the asset is missing), "Made with ♥ by Apero" tag, and a spinner; entry spring animations. (src: `SplashView.swift`)
- The **routing logic lives in `AppCoordinator.start()`** (not the view): ~1.5s minimum delay, ATT prompt (`AdjustManager.requestAttAndWait`), **silent login**, then `stage = onboarded ? .main : .onboarding`. `AppCoordinatorView` swaps Splash for `OnboardingRoot` or `MainTabView`.

## Out of scope (owned elsewhere)
- Onboarding → `onboarding`. Main tabs → `home`/`explore`/`report`. Attribution/ATT → `Tracking/AdjustManager` (shared infra). Auth tokens → `Data/TokenStorage`.

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → indirectly `POST /auth/login` (silent login restores tokens from Keychain, else device-id login). No call from the view itself.
- `contracts/db/schema.sql` → `AuthSession`, `User` (used by the coordinator, not the view).
- `contracts/design/tokens.json` → brand ramp (background).

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: Splash shows for a minimum delay while silent login + ATT complete.
- [ ] AC2: After bootstrap, routes to Onboarding if not onboarded, else to the main tabs.
- [ ] AC3: Missing mascot asset falls back to the SF-Symbol composite without crashing.

## Open questions
- The global "No Internet" sheet's `onTryAgain` (wired at `AppCoordinatorView`) is an empty stub — should Splash/bootstrap support retry on no-network?
