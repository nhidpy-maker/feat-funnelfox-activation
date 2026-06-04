# CONTRIBUTING — cách thay đổi SoT

Mọi thứ vào SoT đều qua một **Pull Request**. Không sửa thẳng trên `main`. PM merge. Đó là
toàn bộ luật; phần dưới chỉ làm cho mượt.

## Đặt tên nhánh
- `digest/<ngày-giờ>` — digest tự mở (decisions/spec/glossary).
- `harvest/<nhãn>` · `reference/<nhãn>` — harvest từ codebase có sẵn.
- `contract/<mô-tả>` — người sửa `contracts/`.
- `spec/<feature>-<mô-tả>` — người sửa spec feature.

## Quy trình đổi contract (quan trọng nhất)
`contracts/` là bề mặt chung mọi feature dựa vào, nên được PM gác cổng qua `CODEOWNERS` —
PR đụng `contracts/**` **không merge được nếu thiếu PM duyệt** (khi đã bật enforcement).

Để đổi contract:
1. Nhánh `contract/<mô-tả>`.
2. Sửa file trong `contracts/` (api / db / design).
3. Trong PR ghi rõ: **vì sao**, và **feature nào bị ảnh hưởng**.
4. PM xem có làm vỡ feature đang chạy không, rồi merge.
5. Agent của feature liên quan nạp contract mới ở lần build sau.

Thêm field tuỳ chọn (additive) → rẻ. Đổi phá vỡ (breaking) → cần ghi chú migration + báo
trước cho team feature bị ảnh hưởng.

## Duyệt một PR digest (PM, ~2 phút)
- Mỗi gạch đầu dòng có khớp một quyết định thật (không phải suy diễn) không?
- Có id tin nhắn nguồn (truy nguồn) không?
- Có tránh đụng `contracts/` không? (CI fail PR gắn nhãn `digest` nếu đụng.)
- Đúng → **Merge**. Lệch → comment hoặc **Close**; cursor đã nhảy nên nó không đề xuất lại.

## ⚠️ Mức enforcement hiện tại: CỔNG MỀM (gói free)
Org đang ở gói GitHub free, nơi **ruleset KHÔNG được ép buộc trên repo private**. Nên các
luật dưới đây đang *cấu hình nhưng chưa chặn về kỹ thuật*:
- Digest **chỉ mở PR** — không bao giờ push thẳng SoT vào `main`.
- Tín hiệu "duyệt giùm" thật sự là **ping Discord ở `#sot-review`** + chính cái PR.
- Cổng vì vậy là **kỷ luật team**: mọi thứ qua PR PM merge. Đừng push thẳng SoT/contract vào
  `main` dù GitHub đang cho phép.

Muốn **ép cứng** (chặn push thẳng, bắt buộc CODEOWNERS duyệt): nâng org lên **GitHub Team** —
ruleset + CODEOWNERS đã cấu hình sẵn sẽ tự kích hoạt, không phải làm lại.

## Cấu hình GitHub (làm 1 lần, khi đã lên GitHub Team)
Settings → Branches → thêm rule cho `main`:
- ✅ Require a pull request before merging
- ✅ Require review from Code Owners  ← cái này ép cổng PM
- ✅ Require status checks to pass → `sot-acceptance`

## Glossary git nhanh (nếu bạn mới dùng GitHub)
- **repo** = thư mục dự án trên GitHub.
- **commit** = một mốc lưu kèm ghi chú.
- **branch (nhánh)** = bản nháp song song; `main` là bản thật, đã duyệt.
- **Pull Request (PR)** = đơn xin gộp nháp vào `main` — nút *Duyệt* của bạn; GitHub hiện diff
  đỏ/xanh. **Merge** = chấp nhận vào `main`.
- **CODEOWNERS** = file ép chữ ký của *bạn* lên `contracts/`.
