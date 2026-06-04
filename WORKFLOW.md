# WORKFLOW — team làm việc với nhau thế nào

Hai vòng chạy song song: **vòng tri thức** (chat → SoT) và **vòng build** (SoT → feature
ship ra). PM ngồi ở cổng của cả hai.

---

## Vòng A — Tri thức (giữ SoT luôn đúng, tự động)

```
team chat trong Discord
   → bot lưu mọi tin nhắn vào raw/                        (BẮT, tự động)
   → mỗi giờ digest chạy `claude -p`, sửa decisions/spec/glossary trên 1 nhánh
   → mở PR, ping PM ở #sot-review                          (ĐỀ XUẤT, tự động)
   → PM mở PR trên điện thoại/máy, đọc diff
       • đúng → Merge   → SoT cập nhật cho cả team + mọi agent
       • sai  → Close / comment → không đổi gì              (DUYỆT, con người)
```

Thứ PM thực sự duyệt: diff nhỏ, dễ đọc ("dời deadline sang X", "thêm AC4 cho Lesson"), mỗi
cái kèm id tin nhắn nguồn. Giữ digest **nhỏ & thường xuyên** để duyệt thành thói quen 2 phút.

**Contract không bao giờ nằm trong PR của digest.** Nếu chat ngụ ý đổi API/DB/design, digest
chỉ *gắn cờ*; người tự mở PR `contracts/` riêng (xem CONTRIBUTING.md).

---

## Vòng B — Build (ship feature SONG SONG vào MỘT build)

Một feature = một team = một folder ở đây (`features/<tên>/`) = một nhánh trong repo app.

```
1. PM viết/duyệt  features/<tên>/spec.md   ← làm gì + acceptance criteria (AC)
2. Dev mở repo APP, nhánh  feat/<tên>-...
3. Dev bảo Claude Code: "nạp features/<tên>/CLAUDE.md từ SoT rồi implement"
      → Claude đọc spec + contracts (API/DB/design) + glossary
      → viết code sau feature flag `feature.<tên>`
      → viết test khớp 1-1 với AC1..N, chạy test            (TỰ TEST)
4. Mở PR trong repo APP
5. CI chạy lại AC test + bộ regression toàn cục             (CỔNG)
      → xanh → merge → đã vào một build, ship dark sau flag
6. Bật flag trong một bản release khi feature sẵn sàng
```

### Vì sao các team không đụng nhau
- Mỗi feature dựa vào `contracts/`, **không bao giờ dựa vào feature khác**.
- Cần thứ feature khác sở hữu? Không thò tay vào code họ — mà **yêu cầu đổi contract**
  (1 PR `contracts/` PM duyệt). Contract là bề mặt chung duy nhất.
- Việc làm dở ship dark sau flag, nên `main` luôn build được.

### Thực tế migration (Languoso)
Code đang tách (`english-tutor-app` + `-onboarding` + `-home` + 2 backend). Đích = một
monorepo, feature là module bật/tắt bằng flag (xem `decisions/0001`). Lộ trình: dựng SoT
trước → gom Xcode về 1 workspace → thêm flag → modular hoá từng feature khi đụng tới. Đừng
để việc tách chặn việc bắt đầu.

---

## Tạo feature mới (checklist)
1. `cp -r features/_TEMPLATE features/<tên>` rồi điền `spec.md` (PM) — mở PR, merge.
2. Sửa `<tên>/CLAUDE.md` trỏ đúng contracts/endpoint mà nó dùng.
3. Cần field API / bảng / token mới → mở PR `contracts/` trước.
4. Trong repo app, nhánh `feat/<tên>-...` rồi build theo `CLAUDE.md`.

## Khởi tạo hệ thống cho APP MỚI
1. Copy cả repo này, xoá rỗng `contracts/ features/ decisions/ glossary.md raw/`.
2. Giữ `tooling/ templates/ .github/ WORKFLOW.md CONTRIBUTING.md` + các guide.
3. Set `.env`, triển khai bot (`tooling/deploy/`), sửa `CODEOWNERS` thành tài khoản PM.

## Ai làm gì
| Vai trò | Sở hữu | Việc thường ngày |
|------|------|--------------|
| PM | cổng merge SoT, `contracts/`, spec | duyệt PR digest, duyệt PR contract, viết spec |
| Dev (+Claude) | code của một feature | build theo `CLAUDE.md`, tự test, PR vào repo app |
| Digest agent | đề xuất chat→SoT | chạy theo lịch; bạn chỉ thấy PR của nó |
