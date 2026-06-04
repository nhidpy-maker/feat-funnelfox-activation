# Data model: screen / flow / config onboarding

Knowhow tái dùng được nhất trong repo: một mô hình **Zod 4** đầy đủ cho JSON onboarding
config-driven. Nếu production cần một schema chính thức cho payload remote-config
`onboarding_active`, đây là điểm khởi đầu mạnh và đã được test kỹ. (src: `src/schema/`)

## Ba tầng shape

```
ActiveConfig  (thứ được publish lên Remote Config)
  └─ flows[]   →  FlowSpec   (một biến thể A/B)
                    └─ screens[]  →  Screen  (discriminated union theo `type`)
                                      └─ spec  (payload riêng theo từng type)
                                      └─ input (cho màn question)
```

## Các loại screen (discriminated union theo `type`)

`splash | story | paywall | question | summary | loading | learning_path`
(src: `schema/screens.ts`). Mỗi screen bọc trong `{ type, id, enabled, spec }`.

| type | spec fields (đáng chú ý) |
|---|---|
| `splash` | `image_url`, `background_color` (#RRGGBB), `min_duration_ms` (mặc định **1500**) |
| `story` | `image_url`, `title`, `subtitle`, `cta_text`, `show_back_button` |
| `paywall` | chỉ `offering_id` — nội dung do `monetization`/RevenueCat sở hữu |
| `question` | `field_key`, `section`, `section_position`, `title`, `subtitle?`, `input`, `cta_text`, `skippable` |
| `summary` | `title`, `cta_text`, `rows[]` gồm `{ label, field_key, style }`; style ∈ `default/highlight/half_left/half_right` |
| `loading` | `title`, `subtitle?`, `lottie_url?`, `min_duration_ms` (mặc định **1500**) |
| `learning_path` | `{}` strict — **nội dung do server sinh**, editor chỉ đặt vị trí màn hình |

> Lưu ý sectioning: `question` mang `section` + `section_position`, còn `FlowSpec` có
> `section_count` — đây là mô hình bộ câu hỏi chia section (phục vụ progress "section X").

## Các loại input của question (discriminated union lồng theo `input.type`)

`text | single_select_list | single_select_cards | grid_tiles` (src: `schema/inputs.ts`)

- `text` — `placeholder`, `max_length` (1–1024), `hint?`, `keyboard` ∈ `default/email/number`
- `single_select_list` — `searchable: bool`, `options[] {value,label,icon_url?}`
- `single_select_cards` — `options[] {value,label, rows[]{left,right}}`
- `grid_tiles` — `columns` (1–4), `options[] {value,label,icon_url?}`

> ⚠️ **Không có multi-select ở đây.** `onboarding/spec.md` AC2 của production yêu cầu
> grid_tiles **multi-select kèm `max_selections`** (vd "chọn 3 chủ đề"). Prototype này có
> `grid_tiles` chỉ single-select và không có `max_selections`. Xem `CONFLICTS.md`.

## FlowSpec  (src: `schema/flow.ts`)

`{ flow_id, name, section_count, screens[] }`
- `flow_id` regex `^[a-z][a-z0-9_]*$`
- `id` của các screen phải **unique trong một flow** (`.refine`)
- `screens` không rỗng

## ActiveConfig — payload được publish (src: `schema/active.ts`)

```jsonc
{
  "schema_version": 1,            // literal
  "published_at": "<ISO8601>",
  "published_by": "<email>",
  "flows": [ { "flow_id", "snapshot_id", "weight" } ],   // 1..3 phần tử
  "fallback_flow_id": "<flow_id>"
}
```
Hai bất biến cross-field do Zod `.refine` áp:
1. **`sum(weight) === 100`** trên các flow (weight nguyên, mỗi cái 0–100).
2. **`fallback_flow_id` phải là một trong các flow đã liệt kê.**

Khớp với mô hình `FlowBucketer` của production (weighted bucketing tất định + sticky +
fallback) — xem `CONFLICTS.md` về cap **tối đa 3 flow** và phần thuật toán
`SHA256(anonId+flowIds) % 100` còn thiếu.

## Canonical screen IDs — screen.id == đúng tên frame Figma

Ràng buộc khéo nhất (src: `schema/canonical-screen-id.ts`). `id` của screen **không** phải
slug tự do — nó phải là đúng tên frame Figma để design và config luôn 1:1 (được tham chiếu
là spec §3.2.1 của onboarding-system spec):

```
Splash · OB01..OB06 · "Paywall 4" · "Paywall 2" · Summarized · Loading
· "Learning Path" · OB-question_NN  (NN = 01..99)
```

Lưu ý các ID này có **dấu cách và hoa/thường lẫn lộn** ("Paywall 4", "Learning Path") — cố
ý, để khớp Figma. `suggestCanonicalId(type, existingIds)` tự gán ID trống kế tiếp (vd
`OB-question_NN` trống tiếp theo, story `OBxx` trống tiếp theo). Check canonical này được
**áp lại lúc publish** trên mọi screen của mọi flow (`publish.ts` gom TẤT CẢ offender vào
`PublishCanonicalIdError` để UI hiện một lượt).

> Mâu thuẫn nội bộ nên biết: `schema/primitives.ts` cũng định nghĩa `ScreenId` = regex
> snake_case, nhưng union của screen lại dùng `CanonicalScreenId`. Primitive `ScreenId`
> snake_case này có vẻ không được dùng cho screen — đừng để bị nhầm.
