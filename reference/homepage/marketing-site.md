# Trang landing marketing — knowhow thiết kế + animation

> Nguồn: `Languoso-Website-0306/` — chủ yếu `Homepage-juan.html` (bản build hiện tại, toàn bộ
> CSS/JS inline) và `uploads/website-gsap-plan.md`. Một bản export thiết kế tĩnh, không phải site
> đã deploy. Phần *copy và mockup* là thật; tầng GSAP là **kế hoạch build**, mới hiện thực một
> phần.

## Design token (hệ token riêng của website)

Định nghĩa trong `Homepage-juan.html` `:root` (dòng 18–30):

- **Brand = một dải blue** (KHÔNG phải indigo của app — xem `CONFLICTS.md`):
  `--blue #1D9BF5`, `--blue-dark #1A90E5`, `--blue-light #98D3FD`. Các component cũng dùng `#3EA5EF`.
- Nền `--bg #F1F5FD`; tint bong bóng `#C2D6DD` / `#98D3FD` / `#41A7F0`.
- Accent: gold `--gold #FFC943` (+ `#FFA839` / `#ED9928`), error `--red #FC4755`.
- Dải text: `#121212 → #262626 → #454545 → #656565 → #878787 → #9DB2CE` (đậm→nhạt).
- Border `#CFD7EA`; surface `#fff` / `#EEF3F8`.
- Font `--font: 'Bricolage Grotesque'` (7 weight TTF self-hosted 200–800) — **khớp với font của
  contract production.**
- Radii `--r-sm 8 / md 12 / lg 16 / xl 20 / pill 24` — **khớp dải radius trong `tokens.json`.**
- **Đổ bóng nút đặc trưng** (đáng giữ — một look "claymorphism" inset nhiều lớp được tái dùng trong
  `BtnPrimary` của iOS):
  ```
  inset -12px -8px 24px rgba(255,255,255,.5),
  0 8px 12px rgba(51,170,255,.3),
  inset 3px 6px 10px rgba(26,144,229,.6),
  inset -3px -3px 1px rgba(244,254,255,.5)
  ```
  Y hệt đổ bóng này xuất hiện trong `ui_kits/components.jsx` `BtnPrimary` — nên web và ngôn ngữ
  thiết kế iOS dùng chung cách xử lý nút này.
- Đổ bóng card `0 4px 24px rgba(0,0,0,.05)` ≈ `shadow.card` của production (`#000` @ .05, y4, r14).

Các section tối kiểu immersive (`.s-speak`, `.s-cta`) dùng gradient navy đậm
(`#0a1628→#0d2044→#061224`) với glow blue dạng radial — cùng thế giới navy tối như stack
`color.component.quiz` của production (`backgroundTop #061226`). Các blob "bg-bubble" trôi nổi có
animation (vòng tròn translucent bị blur, CSS keyframes) tạo không khí cho các section sáng.

## Cấu trúc + copy trang landing (framework HSSBC)

Thứ tự section trong `Homepage-juan.html` (mỗi `<h2 class="section-title">`):

1. **Hero** — "Adapted to your &lt;typing word&gt;" (typewriter JS trên `.typing-word`), hàng stat
   **10,000+** / **4.8★** / **300+** (đếm số khi cuộn), mockup điện thoại.
2. **"Four steps. Every lesson."** — eyebrow "See it in action"; vòng lặp bài học.
3. **IELTS band** — "Know the band you'd actually score." — số band có animation → **7.5**.
4. **Chấm điểm 6 dimension** — "Six dimensions. One combined band." — 6 thanh stat với giá trị demo
   `20/50/100/70/70/70` và màu demo theo từng thanh
   (`#A78BFA #F97316 #06B6D4 #FB7185 #4ADE80 #E879F9`). Các thanh này map về D1–D6 của app.
5. **"Practice with Jamie. Zero judgment."** — mascot, ở đây đặt tên **Jamie** (lưu ý: prototype
   `web-mascot` đặt tên *Reed*, còn spec production chỉ nói "mascot" — tên gọi không nhất quán giữa
   các nguồn; xem `CONFLICTS.md`).
6. **"Adapts to you. Not a fixed course."** — learning path thích ứng.
7. **"Every conversation you'll ever need."** — cây scenario (animation MotionPath đặc trưng dự
   kiến; marketing nói 200+/300+ scenario tuỳ section).
8. **"Goals reached. Receipts inside."** — màn report/dashboard.
9. **FAQ** "Questions, answered." → **CTA** "Set your deadline. Get scored on day one."

## Kế hoạch animation GSAP (`uploads/website-gsap-plan.md`)

Một bản đồ kỹ thuật kỹ lưỡng theo từng section cho tầng animation *dự kiến* (≈18h công, ưu tiên
P0–P3). Đáng giữ làm **playbook** nếu/khi site marketing thật được build:

- **Global:** register ScrollTrigger, ScrollSmoother, SplitText, MotionPathPlugin, Flip,
  CustomEase, DrawSVGPlugin. Hai đường cong `CustomEase` brand (`brandIn`/`brandOut`) +
  `gsap.defaults({ease:"brandOut", duration:0.8})` cho một bản sắc chuyển động nhất quán.
  `ScrollSmoother.create({smooth:1.2, effects:true})` cho cuộn mượt toàn trang.
- **Các khoảnh khắc đặc trưng:** SplitText stagger từng từ cho headline hero; **đếm số** cho IELTS
  band + 6 thanh điểm (`drawSVG` ring + tween bề rộng, `ScrollTrigger.batch` để stagger); **Flip**
  cho morph carousel scenario/mascot; **MotionPath + DrawSVG** "cây tự vẽ ra" cho cây scenario
  (được gọi là animation đặc trưng của trang); logo marquee + counter stats.
- **Pattern perf đáng bê đi:** `force3D` trên các phần tử có animation; chỉ set `will-change` ở
  `onStart`→reset ở `onComplete`; `ScrollTrigger.batch` để gộp các thao tác đọc/ghi DOM; **tắt
  toàn bộ ScrollTrigger dưới 768px** để giảm tải trên mobile.
- **Accessibility:** mọi thứ nằm trong một block `gsap.matchMedia()` khoá theo
  `prefers-reduced-motion` — reduced → tắt hẳn animation.
- Note license: các plugin club của GSAP đã thành **free (tháng 5/2025)** sau khi Webflow mua lại —
  không cần membership Club.

> Cái HTML *thực sự* ship hôm nay nhẹ hơn: headline typewriter, fade-in `.reveal` bằng
> IntersectionObserver, stats đếm số `data-target`, một thanh tiến độ cuộn, và animation bubble
> bằng CSS. Toàn bộ stack GSAP ở trên là mục tiêu hướng tới.

## `ui_kits/*.jsx` — snapshot màn iOS (không phải runtime website)

`components.jsx` (StatusBar, BottomNav, BgEffect, BtnPrimary/Secondary, ProBadge),
`screens-home.jsx`, `screens-other.jsx` là **bản render React của các màn app iOS**, export làm
tài liệu thiết kế tham khảo. Chúng tái dùng cùng bộ token blue (`primary #3EA5EF`, `bg #F1F5FD`,
gold `#FFC943`) và đổ bóng nút nhiều lớp. Các tab `BottomNav` là **Home / Explore / Report** —
khớp tập feature production. Hữu ích để cross-check trực quan thiết kế iOS, không phải component web
để ship.

## Handoff Open-Design (`DESIGN-HANDOFF.md` / `DESIGN-MANIFEST.json`)

Khung export Open-Design generic. Các phần tái dùng được: một **ma trận viewport responsive
2025–2026** để validate (360×800, 390×844, 430×932, 600×960, 820×1180, 1024×768, 1366×768,
1440×900, 1920×1080, tất cả "không cuộn ngang"), một quy tắc **trích token trước khi dựng
component**, và một chính sách **screen-file-first** (mỗi surface = một route riêng; đừng gộp màn
landing + màn app). Lưu ý "color contract" của nó cảnh báo tránh các tông beige/cream/peach —
nhất quán với palette blue lạnh. Coi đây là hướng dẫn quy trình, không phải contract riêng cho
Languoso.
