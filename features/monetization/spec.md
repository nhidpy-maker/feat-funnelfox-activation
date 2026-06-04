# Feature: Monetization

> **Owner (PM):** trungpt · **Status:** harvested (draft) · **Flag:** `feature.monetization`
> Discord channel: **#feat-monetization**
> PM owns this file. The digest agent may append/adjust it from chat decisions in
> #feat-monetization; every change lands via a PR you approve.
> _Body below reverse-engineered from `Presentation/Paywall/*` + `Data/Services/RevenueCat/*` (src: IIP505)._

## Purpose
**RevenueCat-backed subscription paywalls**, shown at named placements, granting a "pro"
entitlement that unlocks lessons and gates onboarding. The app's revenue surface.

## In scope
- `RevenueCatManager` (singleton): configures the RC SDK at launch, syncs the Adjust id into RC, preloads all placement offerings, fetches `customerInfo`, exposes synchronous `isPremium` (checks `entitlements["pro"].isActive`). Purchase by placement/offeringId, restore, and error→toast mapping. (src: `RevenueCatManager.swift`)
- `PaywallGate` (`@Injected`): `show(placement) { isPremium, placement in … }` — short-circuits to success if already premium, otherwise sets `presentedPlacement`. Presented **globally** in `AppCoordinatorView` as a `fullScreenCover`.
- `PaywallPresenter`: loads the RC offering (by placement/offeringId), renders RevenueCatUI's `PaywallView`; falls back to a custom `DefaultPaywallView` when there's no offering; empty → auto-dismiss; premium → dismiss.
- `RevenueCatPurchaseRepository` (actor): wraps `Purchases.shared` offerings/purchase/restore/entitlement checks.
- **Placements wired** (7): `onboarding_paywall_201/202`, `settings`, `lesson_home_click` (Home locked node), `lesson_explore_click` (Explore start, unlocks lesson), `banner_report_click` + `retarget_report_click` (Report).

## Out of scope (owned elsewhere)
- Where each placement is triggered lives in the host feature (home/explore/report/onboarding/setting). Entitlement enforcement is **client-side only** (gates navigation/unlock).

## Contracts this feature depends on
- `contracts/api/openapi.yaml` → primarily RevenueCat SDK (not our API). Backend-side: `POST /subscriptions/stripe/register`, `GET /subscriptions/current` (doc-only) for the web-funnel claim.
- `contracts/db/schema.sql` → `PaywallPlacement` (the 7 placement keys); entitlement id `"pro"`.
- `contracts/design/tokens.json` → `color.component.badge` (pro badge), brand ramp; RevenueCatUI controls most paywall styling.

## Acceptance criteria  (← đây là cổng CI)
- [ ] AC1: `paywallGate.show(placement)` short-circuits to success when already premium; otherwise presents the placement's offering.
- [ ] AC2: A successful purchase/restore flips `isPremium` and dismisses the paywall, firing the completion.
- [ ] AC3: No offering for a placement → falls back to `DefaultPaywallView`.
- [ ] AC4: All 7 placements resolve to an offering (or the fallback).

## Open questions
- `RevenueCatManager.isPremium` has commented test-toggle lines ("duypd — uncomment to restore real entitlement check") — verify the real check is what ships.
- Heavy `print("[Paywall] …")` + `Purchases.logLevel = .debug` left on — strip for release?
- Should entitlement be verified server-side, not just client-side?
