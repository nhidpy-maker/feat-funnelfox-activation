# ⚠️ Conflicts with production SoT

This prototype disagrees with `contracts/` and `features/onboarding/spec.md` in several
places. Each is **"Reference says X / Production says Y → PM decides."** Nothing here is
binding — it's flagged so the PM can decide what (if anything) to reconcile.

Compared against: `features/onboarding/spec.md`, `contracts/api/openapi.yaml`,
`contracts/db/schema.sql`, `contracts/design/tokens.json` (all harvested 2026-06-04).

---

## 1. Image hosting: Strapi vs static.apero.vn + S3  — **real conflict**
- **Reference:** onboarding images are uploaded to and served from **Strapi**
  (`/api/upload` → `uploadToStrapi`, env `STRAPI_BASE_URL`). The resulting URL is stored in
  `image_url` / `icon_url` / `lottie_url`. (src: `src/lib/strapi.ts`, `app/api/upload/route.ts`)
- **Production:** no Strapi anywhere. Static assets come from the read-only CDN
  **`https://static.apero.vn`**, and client uploads go to an **S3 presigned URL** from
  `/upload/presigned-url`. (src: `contracts/api/openapi.yaml` servers + `/upload`)
- → **PM decides** which host onboarding images should live on. If production stays on
  static.apero.vn/S3, the editor's upload path needs rework before it can author real config.

## 2. The `onboarding_active` remote-config payload is not in `contracts/`  — **gap to close**
- **Reference:** publishes a concrete JSON shape (`schema_version:1`, `flows[]`,
  `fallback_flow_id`, weights summing to 100) to the Firebase Remote Config key
  **`onboarding_active`**. (src: `schema/active.ts`, `lib/remote-config.ts`)
- **Production:** `onboarding/spec.md` says the app reads its sequence from `RemoteConfigStore`
  with a bundled-JSON fallback, but **neither the RC key name nor the JSON schema is captured
  in `contracts/`.** The two sides currently agree only by convention.
- → **PM decides** whether to promote this schema into `contracts/` and confirm the iOS
  `RemoteConfigStore` key matches `onboarding_active`. This is the highest-value thing to
  reconcile — it's the actual handshake between editor and app.

## 3. grid_tiles is single-select; no `max_selections`  — **real conflict**
- **Reference:** `grid_tiles` input is **single-select**, no `max_selections` field.
  (src: `schema/inputs.ts`)
- **Production:** `onboarding/spec.md` AC2 explicitly requires grid_tiles **multi-select with
  `max_selections`** ("e.g. pick 3 topics"). Answers feed `topics[]` in `OnboardingRequest`.
- → **PM decides** — the editor cannot currently author the multi-select topic question the
  app needs.

## 4. Question `field_key` is unconstrained vs the fixed OnboardingRequest vocabulary  — **gap**
- **Reference:** `field_key` is any snake_case string; the editor does **not** validate it
  against a known set, and models **no** answer→submission mapping. (src: `schema/primitives.ts`,
  `schema/screens.ts`)
- **Production:** the submission is a fixed shape — `OnboardingRequest` fields `current_cefr`,
  `target_cefr`, `specific_target`, `topics`, `deadline_weeks`, `study_days_per_week`,
  `lessons_per_week`, `persona`, `accent`, `feedback_style`, `l1_language`, `targetLanguage`,
  `user_name`, `age` — with non-trivial mappings (age-range → midpoint, **`deadline_weeks` 999
  sentinel = "help me decide"**, ai-attitude → persona). (src: `contracts/api/openapi.yaml`
  `OnboardingRequest`, `db/schema.sql` `OnboardingSubmission`; `onboarding/spec.md`)
- → **PM decides** whether the editor should constrain/validate `field_key` against the
  OnboardingRequest field set so authored questions actually map to submittable data.

## 5. Loading `min_duration_ms` default 1500 vs finalize ≥8s  — **possible conflict**
- **Reference:** `LoadingSpec.min_duration_ms` defaults to **1500ms**. (src: `schema/screens.ts`)
- **Production:** `onboarding/spec.md` AC4 requires the **finalize submission loading to show
  ≥8s** (min 8000ms) while it races response/timeout/disconnect.
- → **PM decides** — if the editor's `loading` screen IS the finalize loading, the 1500ms
  default contradicts the 8s floor; the editor should either enforce a min or distinguish the
  two loading moments.

## 6. Max-3-flows cap + missing bucketing algorithm  — **minor / informational**
- **Reference:** `ActiveConfig.flows` is capped at **1–3** entries; bucketing semantics are
  implicit (just weights summing to 100). (src: `schema/active.ts`, `app/api/publish/route.ts`)
- **Production:** `FlowBucketer` assigns by **`SHA256(anonId + flowIds) % 100`** weighted,
  **sticky in UserDefaults**, with `fallbackFlowId`. No documented 3-flow cap.
  (src: `onboarding/spec.md` AC1)
- → **PM decides** whether the 3-flow cap is intentional product policy or an arbitrary
  prototype limit. (The weight-sum-100 + fallback-in-flows invariants DO match — good.)

## 7. Web-funnel (funnelfox) email capture is not modeled  — **scope gap**
- **Reference:** the editor authors the in-app screen sequence only; it has **no email field**
  and no funnel/pre-install variant.
- **Production:** there's a no-auth web-funnel endpoint **`/learning/onboarding/funnelfox`**
  that requires a `email` and returns `pathData` with no tokens (pre-install web funnel).
  (src: `contracts/api/openapi.yaml`)
- → **PM decides** whether the "funnel" in this repo's name is meant to cover the funnelfox
  web flow at all, or strictly the in-app onboarding. Today it's in-app only.

---

### Things that AGREE (no action)
- Config-driven remote sequence + bundled fallback + weighted sticky bucketing w/ fallback flow.
- `paywall` screen carries only `offering_id` — content owned by `monetization`/RevenueCat.
- `learning_path` screen has empty spec — content is server-generated via `/learning/onboarding`.
- Screen taxonomy (splash/story/question/paywall + finalize summary/loading/learning-path)
  matches the production Block-A / Block-B model.
