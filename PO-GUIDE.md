# PO-GUIDE — PO/PM vận hành SoT này

> Bộ ba hướng dẫn: `CHAT-GUIDE.md` (cả team chat) · `DEV-GUIDE.md` (dev build) ·
> **`PO-GUIDE.md`** (bạn — người quyết & gác cổng). File này là việc thường ngày của PO.

## Vai trò của bạn
Bạn là **người gác cổng SoT**: mọi thứ vào "bộ não chung" đều qua tay bạn duyệt. Bạn không
code; bạn **quyết cái gì làm, theo hợp đồng nào, và duyệt cái gì được ghi nhớ.**

---

## Việc thường ngày (mỗi ngày vài phút)

### 1. Duyệt PR ở `#sot-review`
Mỗi giờ digest gom quyết định từ chat → mở PR → ping bạn. Bạn:
- Mở PR (xem được trên điện thoại), đọc diff (xanh = thêm).
- Đúng → **Merge**. Sai → comment/Close. (Cursor đã nhảy, nó không đề xuất lại.)
- ~2 phút/lần. Cứ duyệt nhỏ & thường xuyên, đừng để dồn.

### 2. Chốt quyết định trong chat cho rõ
Theo `CHAT-GUIDE.md`: bàn xong thì chốt 1 câu rõ ("✅ Chốt: …"), đúng channel. Phần ghi nhớ
để digest lo — bạn không cần viết tài liệu tay.

### 3. Gác cổng `contracts/`
Khi dev cần đổi API/DB/design, họ mở PR `contracts/`. Bạn xem: có làm vỡ feature đang chạy
không? Hợp lý → merge. Đây là thứ giữ các team không đụng nhau.

---

## Việc theo nhịp sản phẩm

### Tạo feature mới
1. `cp -r features/_TEMPLATE features/<tên>` → điền `spec.md` (Purpose, In scope, **Acceptance
   criteria** = "làm xong nghĩa là gì"). Mở PR → merge.
2. Tạo channel Discord `#feat-<tên>` + thêm channel ID vào `.env` của bot (báo người vận hành tool).
3. Giao dev: "đọc `features/<tên>/CLAUDE.md` rồi build" (DEV-GUIDE).

### Làm version 2 của một feature (KHÔNG đập v1)
Nguyên tắc: **spec tiến hóa + flag mới + 1 decision ghi vì sao.** v1 vẫn chạy tới khi v2 sẵn sàng.
1. **Chốt hướng** ở `#feat-<tên>`: *"Chốt: làm <tên> v2 — <thay đổi>. Lý do: … Chạy A/B với v1."*
2. **Sửa `features/<tên>/spec.md`**: cập nhật In scope + Acceptance criteria mới; ghi flag mới
   `feature.<tên>_v2`; điền dòng v2 vào bảng **Versions / Changelog**. Mở PR → duyệt.
3. **Ghi `decisions/00NN-<tên>-v2.md`**: v2 khác v1 chỗ nào, vì sao, kế hoạch rollout (A/B, %, deadline).
4. **Đụng contract?** Có → PR `contracts/` trước. Không → bỏ qua.
5. Dev build v2 sau flag → v1 vẫn chạy → A/B → ổn thì bật 100%, bỏ v1.
> Chỉ tách `features/<tên-mới>/` khi v2 thật sự là **thứ khác hẳn**, không phải bản nâng cấp.

### Đổi hướng / huỷ feature
Ghi 1 `decisions/` nêu rõ "drop X vì Y" → digest hoặc bạn tự ghi. Spec để `Status: dropped`,
đừng xoá (giữ vết).

---

## Dùng SoT để nắm tình hình & onboard
Hỏi thẳng SoT thay vì đi hỏi người:
```
cd ~/english-tutor-context && claude
> "Hiện có những feature nào, mỗi cái đang ở version mấy, cái nào còn draft?"
> "Core loop + API chấm điểm tóm tắt cho tôi"
```
Người mới (PO/dev/QA) đọc `README` → `CHAT-GUIDE`/`DEV-GUIDE` → hỏi SoT là vào việc được.

## Ranh giới cần nhớ
- **`contracts/` = ràng buộc** (bạn gác cổng). **`reference/` = tham khảo** (không ràng buộc, từ R&D).
- **Digest chỉ đề xuất**, không tự ghi đè — bạn luôn là người chốt cuối.
- **Digest không tự đổi contract** — nó chỉ gắn cờ; đổi contract là PR người mở, bạn duyệt.
