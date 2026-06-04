# Reference: onboarding-funnel

Harvested 2026-06-04 from `~/english-onboarding-editor` (git: `english-onboarding-editor`,
last touched 2026-05-21). **Reference only — not a contract.**

## What it is

A **web admin editor** (Next.js) for authoring the iOS app's **config-driven onboarding
flow**. Product/growth people build the screen sequence (splash → stories → questions →
paywall → summary → loading → learning-path), version it, A/B-weight multiple flows, and
**publish** the result to **Firebase Remote Config** as the `onboarding_active` JSON
parameter that the iOS app reads at launch.

In SoT terms it is the **authoring tool that feeds** the production `onboarding` feature
(`features/onboarding/spec.md`): that spec says the app loads its screen sequence from
`RemoteConfigStore` with a bundled-JSON fallback — *this editor is what produces that
remote config*. The two must agree on the JSON shape (see `CONFLICTS.md`).

## Status

**Prototype / pre-production.** Builds and is well-tested at the unit/integration level
(~50 vitest files), but three external integrations are stubbed pending secrets
(spec §7, see source README):
- **Firebase** service account — Firestore works on the local emulator; the real Remote
  Config `publishTemplate` call throws until creds land (caught → surfaced as HTTP 400).
- **Strapi** image upload — `/api/upload` returns 500; paste direct image URLs instead.
- **Google OAuth** — NextAuth sign-in can't complete; auth-gated E2E tests are skipped.

Firestore security rules are still `allow read, write: if true` (emulator-only; "production
rules added in Phase C" — `firestore.rules`). Not yet deployed.

## Tech stack

- **Next.js 16** App Router, React 19, on port **4002**
- **Firestore** (via `firebase-admin`) — flows, snapshots, active_config
- **Firebase Remote Config** — the `onboarding_active` JSON param consumed by iOS
- **NextAuth v5** (Google provider, email-whitelisted) for admin auth
- **Strapi** for image hosting
- **Zod 4** for all data shapes (the real gold — see `schema-and-screens.md`)
- **Vitest** + Testing Library; **Playwright** for E2E

## Map of the interesting parts

| Area | Where | Note |
|---|---|---|
| **Data model / screen schemas** | `src/schema/*` | The canonical onboarding JSON shape. See `schema-and-screens.md`. |
| **Publish pipeline** | `src/server/publish.ts`, `src/lib/remote-config.ts` | Validate → Firestore → Remote Config. See `architecture.md`. |
| **Versioning (snapshot/revert)** | `src/server/snapshots.ts`, `src/app/api/flows/[id]/revert` | Immutable snapshots, non-destructive revert. |
| **Canonical screen IDs** | `src/schema/canonical-screen-id.ts` | screen.id == exact Figma frame name. |
| **Live preview engine** | `src/components/preview/*` | iPhone-frame renderers per screen type. |
| **JSON diff** | `src/lib/diff.ts` | Recursive path-based diff for the history view. |

## Notes in this folder

- `architecture.md` — Firestore data model, publish pipeline, snapshot/revert versioning, auth.
- `schema-and-screens.md` — the onboarding screen/flow/active-config Zod schemas (the data contract).
- `CONFLICTS.md` — where this prototype disagrees with the production SoT. **Read this.**
