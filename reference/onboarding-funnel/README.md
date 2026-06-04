# Reference: onboarding-funnel

Khai thác ngày 2026-06-04 từ `~/english-onboarding-editor` (git repo:
`english-onboarding-editor`, commit cuối 2026-05-21). **Chỉ là tài liệu tham khảo — KHÔNG
phải contract.** Nó gợi ý chứ không ràng buộc production SoT.

## Đây là gì

Một **web admin editor** (Next.js) để soạn **luồng onboarding config-driven** của app iOS.
Người làm product/growth dựng chuỗi màn hình (splash → stories → questions → paywall →
summary → loading → learning-path), version hoá, gán **A/B weight** cho nhiều flow, rồi
**publish** kết quả lên **Firebase Remote Config** dưới dạng tham số JSON `onboarding_active`
mà app iOS đọc lúc khởi động.

Xét theo SoT, đây là **công cụ authoring nuôi dữ liệu cho** feature `onboarding` production
(`features/onboarding/spec.md`): spec đó nói app nạp chuỗi màn hình từ `RemoteConfigStore`
với bundled-JSON fallback — *editor này chính là thứ sinh ra remote config đó*. Hai bên phải
thống nhất về shape JSON (xem `CONFLICTS.md`).

## Trạng thái

**Prototype / tiền-production.** Build được và có test khá đầy đủ ở mức unit/integration
(~50 file vitest), nhưng ba tích hợp ngoài đang bị stub vì thiếu secret (spec §7, xem README
của repo nguồn):
- **Firebase** service account — Firestore chạy được trên local emulator; lời gọi Remote
  Config `publishTemplate` thật sẽ throw cho tới khi có credential (được catch → trả HTTP 400).
- **Strapi** image upload — `/api/upload` trả 500; tạm thời dán URL ảnh trực tiếp.
- **Google OAuth** — NextAuth sign-in chưa hoàn tất; các E2E test cần auth bị skip.

Firestore security rules vẫn là `allow read, write: if true` (chỉ cho emulator; comment ghi
"production rules added in Phase C" — `firestore.rules`). Chưa deploy thật.

## Tech stack

- **Next.js 16** App Router, React 19, chạy port **4002**
- **Firestore** (qua `firebase-admin`) — flows, snapshots, active_config
- **Firebase Remote Config** — tham số JSON `onboarding_active` mà iOS tiêu thụ
- **NextAuth v5** (Google provider, lọc theo email whitelist) cho admin auth
- **Strapi** để host ảnh
- **Zod 4** cho toàn bộ data shape (đây mới là "vàng" — xem `schema-and-screens.md`)
- **Vitest** + Testing Library; **Playwright** cho E2E

## Bản đồ các phần đáng đọc

| Vùng | Vị trí | Ghi chú |
|---|---|---|
| **Data model / screen schemas** | `src/schema/*` | Shape JSON onboarding chuẩn. Xem `schema-and-screens.md`. |
| **Publish pipeline** | `src/server/publish.ts`, `src/lib/remote-config.ts` | Validate → Firestore → Remote Config. Xem `architecture.md`. |
| **Versioning (snapshot/revert)** | `src/server/snapshots.ts`, `src/app/api/flows/[id]/revert` | Snapshot bất biến, revert không phá huỷ. |
| **Canonical screen IDs** | `src/schema/canonical-screen-id.ts` | screen.id == đúng tên frame Figma. |
| **Live preview engine** | `src/components/preview/*` | Renderer trong khung iPhone theo từng loại màn hình. |
| **JSON diff** | `src/lib/diff.ts` | Diff đệ quy theo path cho màn history. |

## Các note trong thư mục này

- `architecture.md` — Firestore data model, publish pipeline, versioning snapshot/revert, auth.
- `schema-and-screens.md` — Zod schema cho screen/flow/active-config (data contract).
- `CONFLICTS.md` — những chỗ prototype này lệch với production SoT. **Hãy đọc cái này.**
