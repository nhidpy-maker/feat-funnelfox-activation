# ⚠️ Xung đột với production SoT

Prototype này lệch với `contracts/` và `features/onboarding/spec.md` ở vài chỗ. Mỗi mục là
**"Reference nói X / Production nói Y → PM quyết."** Không có gì ở đây mang tính ràng buộc —
chỉ flag lại để PM cân nhắc reconcile.

So sánh với: `features/onboarding/spec.md`, `contracts/api/openapi.yaml`,
`contracts/db/schema.sql`, `contracts/design/tokens.json` (đều harvest ngày 2026-06-04).

---

## 1. Host ảnh: Strapi vs static.apero.vn + S3 — **xung đột thật**
- **Reference:** ảnh onboarding được upload lên và phục vụ từ **Strapi** (`/api/upload` →
  `uploadToStrapi`, env `STRAPI_BASE_URL`). URL trả về được lưu vào `image_url` / `icon_url`
  / `lottie_url`. (src: `src/lib/strapi.ts`, `app/api/upload/route.ts`)
- **Production:** không có Strapi ở đâu cả. Static asset đến từ CDN read-only
  **`https://static.apero.vn`**, còn client upload đi qua **S3 presigned URL** lấy từ
  `/upload/presigned-url`. (src: `contracts/api/openapi.yaml` phần servers + `/upload`)
- → **PM quyết** ảnh onboarding nên nằm trên host nào. Nếu production giữ static.apero.vn/S3,
  đường upload của editor cần làm lại trước khi authoring config thật.

## 2. Payload remote-config `onboarding_active` chưa có trong `contracts/` — **gap cần đóng**
- **Reference:** publish một shape JSON cụ thể (`schema_version:1`, `flows[]`,
  `fallback_flow_id`, weight cộng = 100) lên key Firebase Remote Config **`onboarding_active`**.
  (src: `schema/active.ts`, `lib/remote-config.ts`)
- **Production:** `onboarding/spec.md` nói app đọc chuỗi màn hình từ `RemoteConfigStore` với
  bundled-JSON fallback, nhưng **cả tên key RC lẫn schema JSON đều chưa được ghi vào
  `contracts/`.** Hai bên hiện chỉ "đồng ý ngầm" theo quy ước.
- → **PM quyết** có promote schema này vào `contracts/` không, và xác nhận key
  `RemoteConfigStore` của iOS có khớp `onboarding_active` không. Đây là thứ đáng reconcile
  nhất — nó là cái bắt tay thật sự giữa editor và app.

## 3. grid_tiles là single-select; không có `max_selections` — **xung đột thật**
- **Reference:** input `grid_tiles` là **single-select**, không có field `max_selections`.
  (src: `schema/inputs.ts`)
- **Production:** `onboarding/spec.md` AC2 yêu cầu rõ grid_tiles **multi-select kèm
  `max_selections`** ("vd chọn 3 chủ đề"). Câu trả lời feed vào `topics[]` trong
  `OnboardingRequest`.
- → **PM quyết** — editor hiện **không** authoring được câu hỏi topic multi-select mà app cần.

## 4. `field_key` của question không bị ràng buộc vs vocabulary cố định của OnboardingRequest — **gap**
- **Reference:** `field_key` là chuỗi snake_case bất kỳ; editor **không** validate nó theo
  một tập biết trước, và **không** mô hình hoá việc map answer → submission.
  (src: `schema/primitives.ts`, `schema/screens.ts`)
- **Production:** submission là shape cố định — `OnboardingRequest` gồm `current_cefr`,
  `target_cefr`, `specific_target`, `topics`, `deadline_weeks`, `study_days_per_week`,
  `lessons_per_week`, `persona`, `accent`, `feedback_style`, `l1_language`, `targetLanguage`,
  `user_name`, `age` — với các phép map không tầm thường (age-range → midpoint, **`deadline_weeks`
  sentinel 999 = "help me decide"**, ai-attitude → persona). (src: `contracts/api/openapi.yaml`
  `OnboardingRequest`, `db/schema.sql` `OnboardingSubmission`; `onboarding/spec.md`)
- → **PM quyết** có nên cho editor ràng buộc/validate `field_key` theo tập field của
  OnboardingRequest để câu hỏi được soạn thực sự map ra dữ liệu submit được.

## 5. Loading `min_duration_ms` mặc định 1500 vs finalize ≥8s — **có thể xung đột**
- **Reference:** `LoadingSpec.min_duration_ms` mặc định **1500ms**. (src: `schema/screens.ts`)
- **Production:** `onboarding/spec.md` AC4 yêu cầu **màn loading lúc finalize submission phải
  hiện ≥8s** (tối thiểu 8000ms) trong khi race response/timeout/disconnect.
- → **PM quyết** — nếu màn `loading` của editor CHÍNH LÀ loading lúc finalize, thì mặc định
  1500ms mâu thuẫn với mức sàn 8s; editor nên enforce min, hoặc phân biệt hai thời điểm loading.

## 6. Cap tối đa 3 flow + thiếu thuật toán bucketing — **nhỏ / mang tính thông tin**
- **Reference:** `ActiveConfig.flows` bị cap **1–3** phần tử; ngữ nghĩa bucketing là ngầm
  (chỉ là các weight cộng = 100). (src: `schema/active.ts`, `app/api/publish/route.ts`)
- **Production:** `FlowBucketer` gán bằng **`SHA256(anonId + flowIds) % 100`** có trọng số,
  **sticky trong UserDefaults**, kèm `fallbackFlowId`. Không có tài liệu nào nói cap 3 flow.
  (src: `onboarding/spec.md` AC1)
- → **PM quyết** cap 3 flow là chính sách product cố ý hay chỉ là giới hạn tuỳ tiện của
  prototype. (Hai bất biến weight-sum-100 + fallback-thuộc-flows thì KHỚP — tốt.)

## 7. Web-funnel (funnelfox) bắt email chưa được mô hình hoá — **gap về scope**
- **Reference:** editor chỉ authoring chuỗi màn hình trong app; **không có field email** và
  không có biến thể funnel/pre-install.
- **Production:** có endpoint web-funnel no-auth **`/learning/onboarding/funnelfox`** yêu cầu
  `email` và trả `pathData` không kèm token (web funnel trước khi cài app).
  (src: `contracts/api/openapi.yaml`)
- → **PM quyết** chữ "funnel" trong tên repo này có ý bao hàm luồng web funnelfox không, hay
  chỉ thuần onboarding trong app. Hiện tại nó chỉ là in-app.

---

### Những điểm ĐỒNG THUẬN (không cần làm gì)
- Chuỗi remote config-driven + bundled fallback + weighted sticky bucketing có fallback flow.
- Màn `paywall` chỉ mang `offering_id` — nội dung do `monetization`/RevenueCat sở hữu.
- Màn `learning_path` có spec rỗng — nội dung do server sinh qua `/learning/onboarding`.
- Taxonomy màn hình (splash/story/question/paywall + finalize summary/loading/learning-path)
  khớp mô hình Block-A / Block-B của production.
