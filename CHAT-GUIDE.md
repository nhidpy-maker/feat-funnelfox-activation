# CHAT-GUIDE — cách chat để hệ thống tự ghi nhớ

> Đoạn này cũng là nội dung để **pin lên Discord** (`#announcements` hoặc đầu mỗi channel).
> Người mới vào team đọc file này là hiểu cách làm việc.

## Cơ chế (1 câu)
Một con bot ghi lại tin nhắn trong các channel → **mỗi giờ AI tự đọc, lọc ra những gì đã *chốt*** →
đề xuất ghi vào "bộ não chung" (Source of Truth) → **PM duyệt** là xong. Cả team và AI sau này
đều đọc từ bộ não đó.

---

## 3 điều khi chat

### 1️⃣ Chốt cái gì thì viết RÕ thành 1 câu
Bàn bao nhiêu cũng được, nhưng cuối cùng chốt một câu gọn:

> ✅ Chốt: onboarding bỏ bước hỏi tuổi, chỉ hỏi mục tiêu + deadline
> ✅ Quyết định: dùng Kling cho video, bỏ Veo
> ✅ Drop leaderboard ở V2, để V3 — vì làm chậm màn home

Dùng chữ **"Chốt / Quyết định / Drop / Deadline"** cho chắc. Kèm lý do ngắn càng tốt
(AI ghi cả "vì sao", sau này đỡ quên).

### 2️⃣ Nói đúng channel
| Loại nội dung | Channel | Vào đâu trong bộ não |
|---|---|---|
| Quyết định của 1 feature | `#feat-<tên>` | `features/<tên>/spec.md` |
| Đụng API / DB / Tracking | `#api`, `#database`, `#event-tracking` | *gắn cờ* "cần đổi contract" (PM xử lý) |
| Quyết định chung cả sản phẩm | `#decisions` | `decisions/` |
| Tám, hỏi vặt | `#general` | **bot KHÔNG ghi** |

### 3️⃣ Cái gì chưa chốt thì AI bỏ qua
"Hay là mình thử...", tranh luận chưa ngã ngũ, đùa giỡn → AI **không** ghi.
Chỉ khi có *kết luận* nó mới ghi. Cứ thảo luận thoải mái, chỉ cần chốt rõ ở cuối.

---

## Ăn / Trượt — ví dụ nhanh
| ✅ AI ghi được | ❌ AI bỏ qua |
|---|---|
| "Chốt: quiz cho làm lại tối đa 3 lần" | "quiz làm lại mấy lần thì hợp lý ta?" |
| "Deadline beta: 20/06" | "chắc cuối tháng xong nhỉ" |
| "Từ giờ gọi 'phiên học' là 'session'" | "session với buổi khác gì nhau?" |
| "API thêm field streak_count vào /quiz/score" | "streak tính sao đây mọi người" |

## Lưu ý quan trọng
- **Không ai cần tự ngồi viết tài liệu.** Cứ chat + chốt rõ, phần ghi nhớ để hệ thống lo.
- **PM duyệt lần cuối**: AI chỉ *đề xuất*; nó không tự ghi đè. PM xem trong `#sot-review` rồi mới merge.
- **Contract (API/DB/design) AI không tự sửa** — nó chỉ gắn cờ, PM mở PR riêng để đổi.
