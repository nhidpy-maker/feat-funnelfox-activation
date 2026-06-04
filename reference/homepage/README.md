# homepage — website marketing Languoso + hướng dẫn AI-core API

> **Chỉ là tài liệu tham khảo.** Khai thác ngày 2026-06-04 từ `~/Languoso homepage` (bản export
> `Languoso-Website-0306` + một file `API_INTEGRATION.md` ở cấp gốc). Đây là tài liệu R&D /
> prototype / hỗ trợ, **không** phải contract production. Đọc `CONFLICTS.md` trước khi bê bất cứ
> thứ gì vào `contracts/` hay `features/`.

## Đây là gì

Hai thứ không liên quan đến nhau gói chung trong một thư mục:

1. **Một trang landing marketing** cho app luyện nói tiếng Anh trên iOS — một file
   `Homepage-juan.html` (~2.500 dòng, toàn bộ CSS/JS inline) tự đứng độc lập, cộng một bản export
   Open-Design (`DESIGN-HANDOFF.md`, `DESIGN-MANIFEST.json`), một **kế hoạch animation GSAP** chi
   tiết (`uploads/website-gsap-plan.md`), các file font Bricolage Grotesque, và ~80 mockup PNG/SVG
   đã export. Có hai biến thể HTML (`Homepage-juan.html` = bản hiện tại, `uploads/homepage-v4.html`
   = bản cũ). Cũng có `privacy.html` / `terms.html` và các file PDF policy tương ứng. Xem
   `marketing-site.md`.

2. **`API_INTEGRATION.md`** (~1.460 dòng) — hướng dẫn tích hợp dành cho dev của backend
   **"AI Core English Tutor"**: API chatbot dạy bài + chấm điểm + sinh learning-path ở mức thô.
   Đây mới là "vàng" — nó ghi lại *ngữ nghĩa* (công thức chấm điểm, 6 dimension, engine swap bài
   thích ứng, cơ chế phạt quiz, hành vi nudge) mà `contracts/api/openapi.yaml` production chỉ tóm
   tắt. Xem `ai-core-api.md`.

## Trạng thái

- **Trang marketing:** bản export thiết kế / prototype. HTML tĩnh với một tầng animation GSAP
  *dự kiến* (chưa nối dây) — `website-gsap-plan.md` là kế hoạch build, còn HTML chỉ hiện thực một
  tập nhẹ hơn (headline gõ chữ, reveal bằng IntersectionObserver, đếm số stats, thanh tiến độ
  cuộn). Chưa phải site production đã deploy (không framework, không build, không analytics). Phần
  copy và mockup là thật và cập nhật tới đầu tháng 6/2026.
- **`API_INTEGRATION.md`:** một doc tích hợp đang được maintain — header của nó ghi "Updated
  2026-06-02 — base URL + auth corrected to match the live backend", và nó deprecate rõ ràng host
  cũ `http://45.78.203.38:8015` + token tĩnh `Bearer english-tutor`. Vậy nó bám một backend
  **live**, nhưng mô tả một **tầng API khác** so với contract iOS production (xem bên dưới).

## Tech stack

- **Marketing:** HTML/CSS/JS viết tay, không framework. Font **Bricolage Grotesque** (7 weight,
  TTF self-hosted). Stack animation dự kiến: **GSAP** + ScrollTrigger, ScrollSmoother, SplitText,
  MotionPathPlugin, Flip, CustomEase, DrawSVGPlugin (tất cả đều free từ khi GSAP gia nhập Webflow,
  tháng 5/2025). Các `ui_kits/*.jsx` là snapshot React của **các màn app iOS** (Home, Explore,
  Report, v.v.), ship dưới dạng tài liệu thiết kế tham khảo, không phải runtime của website.
- **API doc:** mô tả một host chạy chatbot **dạng OpenAI-Assistants** (`/threads` + `/runs`, SSE)
  cộng các service chấm điểm/learning-path **dạng FastAPI** (`/v1/scoring/*`,
  `/v1/learning-path/*`). Chấm điểm phát âm dùng **Gemini 2.5 Flash**.

## Bản đồ các phần đáng chú ý

| Vùng | File | Ghi chú |
|---|---|---|
| **Ngữ nghĩa AI-core API** (vàng) | `API_INTEGRATION.md` | Công thức LScore, D1–D6, swap thích ứng, phạt quiz, nudge. Xem `ai-core-api.md`. |
| **Kế hoạch animation GSAP** | `…/uploads/website-gsap-plan.md` | Bản đồ kỹ thuật theo từng section (8 section), pattern perf + reduced-motion, thứ tự ưu tiên build. |
| **Design token marketing** | `…/Homepage-juan.html` `:root` (dòng 18–30) | Dải brand xanh, accent gold/red, radii, đổ bóng nút inset đặc trưng. |
| **Cấu trúc + copy trang landing** | `…/Homepage-juan.html` | Hero → IELTS band → 6-dimension → "Practice with Jamie" → adaptive path → scenarios → report → FAQ → CTA. |
| **Snapshot màn iOS** | `…/ui_kits/components.jsx`, `screens-home.jsx`, `screens-other.jsx` | Bản render React của các màn app (StatusBar/BottomNav/buttons + Home/Explore/Report). |
| **Contract handoff Open-Design** | `…/DESIGN-HANDOFF.md`, `DESIGN-MANIFEST.json` | Ma trận viewport responsive, quy tắc trích token, chính sách screen-file-first. |

## Các note trong thư mục này

- `marketing-site.md` — design token, kế hoạch GSAP, bản đồ section/copy, hệ responsive.
- `ai-core-api.md` — **viên ngọc quý**: mô hình chấm điểm, các dimension, engine thích ứng, phần
  toán của learning-path, và các hành vi hội thoại nằm sau contract production.
- `CONFLICTS.md` — **hãy đọc cái này** — nơi tài liệu này lệch với production SoT (chủ yếu: API
  doc mô tả một *tầng API khác* so với `contracts/api/openapi.yaml`, và màu brand marketing là
  blue chứ không phải indigo của app).
