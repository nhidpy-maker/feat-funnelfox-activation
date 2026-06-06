# 0007 — Kiểm tra subscription/entitlement phía Backend (thay vì chỉ RevenueCat client)

- **Date:** 2026-06-06
- **Status:** accepted
- **Deciders:** as.quanbui (BE lead, quyết trong #api)
- **Source:** discord msg 1512689752317628527, 1512691332752211988, 1512692040239022160

## Decision
Chuyển việc check subscription/entitlement sang **Backend** thay vì xử lý hoàn toàn qua
RevenueCat ở client như trước. BE check thẳng từ nguồn **Apple Store** (App Store Server),
và lo luôn các case như **cancel / restore**.

## Why
RevenueCat (RevCat) bị **delay** khi cập nhật trạng thái sub, kém tin cậy. BE đọc trực
tiếp từ Apple Store nên chính xác hơn và bao phủ được nhiều case (cancel, restore) ngay
tại nguồn. Đây cũng là câu trả lời cho câu hỏi mở "entitlement có nên verify ở phía
server không" trong `features/monetization/spec.md`.

## Consequences
- `features/monetization/spec.md`: trạng thái premium/entitlement không còn **chỉ** được
  enforce ở client qua RevCat; BE trở thành nguồn xác thực sub. Cập nhật mục "Ngoài phạm
  vi" và "Câu hỏi mở" tương ứng.
- iOS cần **research** vì luồng khác Android (không bê nguyên từ Artimind sang được).
  (src: 1512694133427408938)
- ⚠️ Cần PR contract (PM/dev tự mở): endpoint BE check subscription, App Store Server
  Notifications **webhook**, và **cert** để verify webhook. Xem mục CONTRACT trong digest.
