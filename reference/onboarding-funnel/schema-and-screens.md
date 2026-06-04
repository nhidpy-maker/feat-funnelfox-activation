# Onboarding screen / flow / config data model

The most reusable knowhow in this repo: a complete **Zod 4** model of the config-driven
onboarding JSON. If production ever needs a formal schema for the `onboarding_active`
remote-config payload, this is a strong, battle-tested starting point. (src: `src/schema/`)

## Three-level shape

```
ActiveConfig  (what gets published to Remote Config)
  └─ flows[]   →  FlowSpec   (one A/B variant)
                    └─ screens[]  →  Screen  (discriminated union on `type`)
                                      └─ spec  (per-type payload)
                                      └─ input (for question screens)
```

## Screen types (discriminated union on `type`)

`splash | story | paywall | question | summary | loading | learning_path`
(src: `schema/screens.ts`). Each screen wraps `{ type, id, enabled, spec }`.

| type | spec fields (notable) |
|---|---|
| `splash` | `image_url`, `background_color` (#RRGGBB), `min_duration_ms` (default **1500**) |
| `story` | `image_url`, `title`, `subtitle`, `cta_text`, `show_back_button` |
| `paywall` | `offering_id` only — content owned by `monetization`/RevenueCat |
| `question` | `field_key`, `section`, `section_position`, `title`, `subtitle?`, `input`, `cta_text`, `skippable` |
| `summary` | `title`, `cta_text`, `rows[]` of `{ label, field_key, style }`; style ∈ `default/highlight/half_left/half_right` |
| `loading` | `title`, `subtitle?`, `lottie_url?`, `min_duration_ms` (default **1500**) |
| `learning_path` | `{}` strict — **content is server-generated**, editor only places the screen |

## Question input types (nested discriminated union on `input.type`)

`text | single_select_list | single_select_cards | grid_tiles` (src: `schema/inputs.ts`)

- `text` — `placeholder`, `max_length` (1–1024), `hint?`, `keyboard` ∈ `default/email/number`
- `single_select_list` — `searchable: bool`, `options[] {value,label,icon_url?}`
- `single_select_cards` — `options[] {value,label, rows[]{left,right}}`
- `grid_tiles` — `columns` (1–4), `options[] {value,label,icon_url?}`

> ⚠️ **No multi-select here.** Production `onboarding/spec.md` AC2 requires grid_tiles
> multi-select with `max_selections` (e.g. "pick 3 topics"). This prototype's `grid_tiles`
> is single-select only and has no `max_selections`. See `CONFLICTS.md`.

## FlowSpec  (src: `schema/flow.ts`)

`{ flow_id, name, section_count, screens[] }`
- `flow_id` regex `^[a-z][a-z0-9_]*$`
- screen `id`s must be **unique within a flow** (`.refine`)
- `screens` non-empty

## ActiveConfig — the published payload (src: `schema/active.ts`)

```jsonc
{
  "schema_version": 1,            // literal
  "published_at": "<ISO8601>",
  "published_by": "<email>",
  "flows": [ { "flow_id", "snapshot_id", "weight" } ],   // 1..3 entries
  "fallback_flow_id": "<flow_id>"
}
```
Two cross-field invariants enforced by Zod `.refine`:
1. **`sum(weight) === 100`** across flows (integer weights, each 0–100).
2. **`fallback_flow_id` must be one of the listed flows.**

This matches the production `FlowBucketer` model (deterministic weighted bucketing +
sticky + fallback) — see `CONFLICTS.md` for the **max-3-flows** cap and the missing
`SHA256(anonId+flowIds) % 100` algorithm note.

## Canonical screen IDs — screen.id == exact Figma frame name

The cleverest constraint (src: `schema/canonical-screen-id.ts`). A screen's `id` is **not**
a free slug — it must be the exact Figma frame name so design and config stay 1:1
(referenced as spec §3.2.1 of the onboarding-system spec):

```
Splash · OB01..OB06 · "Paywall 4" · "Paywall 2" · Summarized · Loading
· "Learning Path" · OB-question_NN  (NN = 01..99)
```

Note these contain **spaces and mixed case** ("Paywall 4", "Learning Path") — deliberately,
to mirror Figma. `suggestCanonicalId(type, existingIds)` auto-assigns the next free ID
(e.g. next free `OB-question_NN`, next free story `OBxx`). This canonical check is
**re-enforced at publish time** across every screen of every flow (`publish.ts` collects
ALL offenders into a `PublishCanonicalIdError` so the UI shows them at once).

> Internal tension worth knowing: `schema/primitives.ts` also defines a `ScreenId` =
> snake_case regex, but the screen union uses `CanonicalScreenId` instead. The snake_case
> `ScreenId` primitive appears unused for screens — don't be misled by it.
