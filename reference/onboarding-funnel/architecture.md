# Architecture: data model, publish pipeline, versioning

How the editor stores, versions, and ships onboarding config. Reusable patterns even if
the production stack differs.

## Firestore data model

```
flows/{flowId}                       FlowMeta: { name, created_at, created_by, latest_snapshot_id, _ts }
  snapshots/{snapshotId}             Snapshot (immutable): { id, flow_id, parent_snapshot_id,
                                       author_email, committed_at, commit_message, spec: FlowSpec }
active_config/current                ActiveConfig — the single live published config
  history/{pubId}                    one ActiveConfig copy per publish (audit trail)
```
(src: `src/server/flows.ts`, `snapshots.ts`, `publish.ts`)

### Snapshot versioning — immutable, git-like (src: `server/snapshots.ts`)

- Every save = a **new immutable snapshot** with a `parent_snapshot_id` pointer → snapshots
  form a linked history chain per flow. The flow doc's `latest_snapshot_id` is the HEAD.
- `saveSnapshot` re-validates the spec through `FlowSpecSchema` before writing — bad specs
  never persist.
- IDs via nanoid with type prefixes: `flow_…`, `snap_…`, `pub_…` (src: `lib/id.ts`).

### Non-destructive revert (src: `app/api/flows/[id]/revert/route.ts`)

Reverting to an old snapshot does **not** delete history — it reads the old snapshot's
`spec` and writes it as a **new** snapshot (`commit_message: "revert to <id>"`). The
timeline only ever grows forward. Clean pattern worth keeping.

## Publish pipeline (src: `server/publish.ts` → `lib/remote-config.ts`)

`publishActive(input)` does, in order — **fail-fast before any write**:
1. Parse input (Zod): 1–3 flows, each `{flow_id, snapshot_id, weight}`, + `fallback_flow_id`.
2. **Verify every chosen snapshot exists** (throws if a snapshot_id is missing).
3. **Canonical-ID gate**: every `screen.id` across every flow must pass `CanonicalScreenId`;
   collect ALL offenders → `PublishCanonicalIdError` (HTTP 400, lists every bad id).
4. Build the `ActiveConfig` and validate it (weights sum to 100, fallback ∈ flows).
5. Write `active_config/current`, append to `active_config/current/history/{pubId}`.
6. **`writeOnboardingActive`** → push to Firebase Remote Config.

### Remote Config write (src: `lib/remote-config.ts`)

Read-modify-validate-publish on the RC template:
```
template = { ...current, parameters: { ...current.parameters,
  onboarding_active: { defaultValue: { value: JSON.stringify(payload) }, valueType: 'JSON' } } }
rc.validateTemplate(template) → rc.publishTemplate(validated)
```
Only the `onboarding_active` parameter is touched; all other RC params are preserved.
**This `onboarding_active` key + its JSON shape is the de-facto contract with the iOS app**
and is not yet captured in `contracts/` — see `CONFLICTS.md`.

## Live preview engine (src: `components/preview/`)

`PreviewRoot` renders the flow inside an `IPhoneFrame` with prev/next cursor navigation,
**stepping only through `enabled` screens** (disabled screens are skipped in preview, as
they would be at runtime). One renderer per screen type + per input type. These are
**approximations** of the iOS UI for editorial preview — not pixel-accurate to
`contracts/design/tokens.json` (the editor is shadcn/slate-themed).

## JSON diff for history (src: `lib/diff.ts`)

`diffJson(a, b)` — recursive, returns flat `{path, kind: added|removed|changed, before?, after?}`
entries with dotted/indexed paths (`screens[2].spec.title`). Short-circuits equal subtrees
via `JSON.stringify`. Powers the snapshot DiffView. Generic and dependency-free — liftable.

## Auth & access (src: `lib/auth.ts`, `lib/email-whitelist.ts`, `middleware.ts`)

- NextAuth v5, **Google provider only**, gated by `ADMIN_EMAIL_WHITELIST` (comma-separated)
  in the `signIn` callback.
- Edge `middleware.ts` does a **lightweight cookie presence check** only (`authjs.session-token`
  / `__Secure-authjs.session-token`) to redirect to `/login` — it deliberately does NOT run
  `auth()`/`loadEnv()` at the edge; full JWT validation happens in RSC/route handlers.
- Lazy NextAuth init via a Proxy so importing the pure `isWhitelisted` helper doesn't require
  env vars (nice testability trick).

## Gotchas

- **Env var name drift**: source `README.md` documents `STRAPI_URL` / `STRAPI_TOKEN`, but the
  code + `.env.example` use **`STRAPI_BASE_URL` / `STRAPI_API_TOKEN`**. Trust the code.
- **Two middleware files**: `middleware.ts` (root) and `src/middleware.ts` both exist; Next.js
  uses one — verify which is active before relying on matcher config.
- Firestore rules are wide-open (emulator). Do not treat this as a security reference.
