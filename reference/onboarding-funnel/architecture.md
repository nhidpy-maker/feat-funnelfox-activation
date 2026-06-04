# Architecture: data model, publish pipeline, versioning

Cách editor lưu, version hoá và ship onboarding config. Nhiều pattern tái dùng được kể cả
khi stack production khác.

## Firestore data model

```
flows/{flowId}                       FlowMeta: { name, created_at, created_by, latest_snapshot_id, _ts }
  snapshots/{snapshotId}             Snapshot (bất biến): { id, flow_id, parent_snapshot_id,
                                       author_email, committed_at, commit_message, spec: FlowSpec }
active_config/current                ActiveConfig — bản config đang live duy nhất
  history/{pubId}                    mỗi lần publish lưu 1 bản copy ActiveConfig (audit trail)
```
(src: `src/server/flows.ts`, `snapshots.ts`, `publish.ts`)

### Snapshot versioning — bất biến, kiểu git (src: `server/snapshots.ts`)

- Mỗi lần save = một **snapshot bất biến mới** kèm con trỏ `parent_snapshot_id` → các
  snapshot tạo thành chuỗi history liên kết theo từng flow. `latest_snapshot_id` trên doc
  của flow là HEAD.
- `saveSnapshot` re-validate spec qua `FlowSpecSchema` trước khi ghi — spec sai không bao
  giờ được lưu.
- ID dùng nanoid kèm prefix theo loại: `flow_…`, `snap_…`, `pub_…` (src: `lib/id.ts`,
  alphabet `a-z0-9`, dài 10).

### Revert không phá huỷ (src: `app/api/flows/[id]/revert/route.ts`)

Revert về snapshot cũ **không** xoá history — nó đọc `spec` của snapshot cũ rồi ghi thành
một snapshot **mới** (`commit_message: "revert to <id>"`). Timeline chỉ tiến về phía trước.
Pattern sạch, đáng giữ.

## Publish pipeline (src: `server/publish.ts` → `lib/remote-config.ts`)

`publishActive(input)` chạy theo thứ tự — **fail-fast trước khi ghi bất cứ gì**:
1. Parse input (Zod): 1–3 flow, mỗi flow `{flow_id, snapshot_id, weight}`, + `fallback_flow_id`.
2. **Kiểm tra mọi snapshot được chọn có tồn tại** (throw nếu thiếu `snapshot_id`).
3. **Canonical-ID gate**: mọi `screen.id` của mọi flow phải pass `CanonicalScreenId`; gom
   TẤT CẢ offender → `PublishCanonicalIdError` (HTTP 400, liệt kê hết các id sai).
4. Dựng `ActiveConfig` và validate (tổng weight = 100, fallback ∈ flows).
5. Ghi `active_config/current`, append vào `active_config/current/history/{pubId}`.
6. **`writeOnboardingActive`** → đẩy lên Firebase Remote Config.

### Ghi Remote Config (src: `lib/remote-config.ts`)

Read-modify-validate-publish trên RC template:
```
template = { ...current, parameters: { ...current.parameters,
  onboarding_active: { defaultValue: { value: JSON.stringify(payload) }, valueType: 'JSON' } } }
rc.validateTemplate(template) → rc.publishTemplate(validated)
```
Chỉ tham số `onboarding_active` bị đụng tới; mọi param RC khác được giữ nguyên.
**Key `onboarding_active` + shape JSON của nó chính là contract de-facto với app iOS**, và
hiện **chưa** được ghi vào `contracts/` — xem `CONFLICTS.md`.

## Live preview engine (src: `components/preview/`)

`PreviewRoot` render flow trong một `IPhoneFrame` với điều hướng prev/next, **chỉ duyệt qua
các màn `enabled`** (màn disabled bị bỏ qua trong preview, giống lúc runtime). Mỗi loại màn
hình + mỗi loại input có một renderer riêng. Đây là **bản gần đúng** UI iOS để preview lúc
biên tập — **không** pixel-perfect theo `contracts/design/tokens.json` (editor dùng theme
shadcn/slate).

## JSON diff cho history (src: `lib/diff.ts`)

`diffJson(a, b)` — đệ quy, trả về danh sách phẳng `{path, kind: added|removed|changed,
before?, after?}` với path dạng dotted/indexed (`screens[2].spec.title`). Short-circuit các
subtree bằng nhau qua `JSON.stringify`. Cấp dữ liệu cho DiffView của snapshot. Generic,
không phụ thuộc thư viện ngoài — bê đi tái dùng được.

## Auth & access (src: `lib/auth.ts`, `lib/email-whitelist.ts`, `middleware.ts`)

- NextAuth v5, **chỉ Google provider**, chặn bằng `ADMIN_EMAIL_WHITELIST` (phân tách bằng
  dấu phẩy) trong callback `signIn`.
- Edge `middleware.ts` chỉ làm **kiểm tra sự hiện diện của cookie** (`authjs.session-token`
  / `__Secure-authjs.session-token`) để redirect sang `/login` — cố ý KHÔNG chạy
  `auth()`/`loadEnv()` ở edge; việc validate JWT đầy đủ diễn ra trong RSC/route handler.
  Matcher: `/flows`, `/publish`, `/api/flows`, `/api/publish`, `/api/upload`.
- NextAuth được init lazy qua một Proxy để khi import helper thuần `isWhitelisted` không cần
  có env var (mẹo dễ test).

## Gotchas

- **Lệch tên env var**: `README.md` của repo nguồn ghi `STRAPI_URL` / `STRAPI_TOKEN`, nhưng
  code + `.env.example` dùng **`STRAPI_BASE_URL` / `STRAPI_API_TOKEN`**. Tin theo code.
- **Hai file middleware**: `middleware.ts` (gốc) và `src/middleware.ts` cùng tồn tại; Next.js
  chỉ dùng một — xác minh file nào đang active trước khi dựa vào cấu hình matcher.
- Firestore rules đang mở toang (`allow read, write: if true`, cho emulator). **Đừng** coi
  đây là tài liệu tham khảo bảo mật.
