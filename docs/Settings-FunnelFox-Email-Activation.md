# Settings - FunnelFox Email Activation

**Link Figma**: [Settings - FunnelFox](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-5909)

---

## Flow

User mua subscription qua web FunnelFox (Stripe) trước khi cài app. Sau khi cài app, user vào Settings → Activate Email để liên kết email và nhận Pro plan. Email chỉ được kích hoạt trên một thiết bị duy nhất. V1 chỉ đồng bộ email, không đồng bộ các thông tin onboarding khác từ FunnelFox.

---

## Functional Requirement

### AC1: Settings - Trạng thái Email row

| Scenario | Given | When | Then | Note | Link UI | Updated Time |
|---|---|---|---|---|---|---|
| **1. Free plan - chưa nhập email** | User chưa có Pro; Chưa từng nhập email | User mở Settings | Row "Activate Email" hiển thị không có sublabel email | | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6613) | 05 Jun 2026 |
| **2. Đã nhập email - chưa kích hoạt** | User đã từng nhập email (kết quả synced: false) | User mở Settings | Row "Activate Email" + sublabel là email đã lưu | Email được lưu vào profile dù activation không thành công | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-5910) | 05 Jun 2026 |
| **3. Đã activate thành công** | User đã activate email FunnelFox thành công | User mở Settings | Row label đổi thành "Email" + sublabel là email đã liên kết; Row "Help & Support" hiển thị | Row "Activate Email" biến mất sau khi activate thành công | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6033) | 05 Jun 2026 |

### AC2: Activate Email screen

| Scenario | Given | When | Then | Note | Link UI | Updated Time |
|---|---|---|---|---|---|---|
| **1. Mở màn Activate Email** | User ở Settings | Tap row "Activate Email" | Màn "Activate Email" mở với input field; Button "Activate Email" ở bottom, nếu không có bất cứ ký tự nào => disable nút CTA button | click vào input field, hiển thị con nhảy để nhập text | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6445) | 05 Jun 2026 |
| **2. Activate - email đã mua trên FunnelFox** | User nhập email đã mua subscription trên FunnelFox; Email chưa được dùng trên device nào khác | Tap "Activate Email" | Gọi POST /subscriptions/stripe/register với email; Response synced: true → hiển thị màn Activation Success; Sau loading xong → điều hướng về Home với full Pro UI | Email chỉ activate được trên 1 device duy nhất | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6502) | 05 Jun 2026 |
| **3. Activate - email không hợp lệ hoặc đã dùng** | Email không tồn tại trong hệ thống FunnelFox, hoặc đã được activate trên device khác | Tap "Activate Email" | Response synced: false → quay về Settings; Không hiển thị error; Email được cập nhật vào profile (lưu lại làm sublabel) | Email dùng trên device khác được xử lý như email chưa mua - không có thông báo gì | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-5910) | 05 Jun 2026 |

### AC3: Activation Success

| Scenario | Given | When | Then | Note | Link UI | Updated Time |
|---|---|---|---|---|---|---|
| **1. Hiển thị màn activation success** | API trả về synced: true | Sau khi activate thành công | Màn full-screen với mascot 3D + loading spinner; Khi loading xong → navigate về Home | Toàn bộ UI app chuyển sang Pro plan sau bước này | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6502) | 05 Jun 2026 |

### AC4: Change Email

| Scenario | Given | When | Then | Note | Link UI | Updated Time |
|---|---|---|---|---|---|---|
| **1. Đổi email sau khi đã activate** | User đã activate thành công, Settings hiển thị row "Email" | Tap row "Email" | Hiển thị 2 options change email và help & support | V1 không giới hạn số lần đổi email | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6928) | 05 Jun 2026 |
| **2. Đổi email - click change emails** | User đã activate thành công | User click vào change emails | Mở lại màn Activate Email với email cũ pre-fill; Logic activate y hệt lần đầu: synced: true → success, synced: false → lưu email, về Settings | | | |

### AC5: Help & Support - Subscription Support

| Scenario | Given | When | Then | Note | Link UI | Updated Time |
|---|---|---|---|---|---|---|
| **1. Mở Help & Support** | Settings hiển thị row "Help & Support" | Tap "Help & Support" | Màn Help & Support mở với danh sách topic; Có contact email support@languoso.ai | Row "Help & Support" chỉ hiển thị khi user đã nhập email (dù chưa activate thành công) | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6149) | 05 Jun 2026 |
| **2. Gửi Subscription Support** | User chọn topic "Subscription Support" | Nhập mô tả vấn đề → tap "Send Email" | Text area pre-fill: `Please support me with: [subscription issue description]` - user edit được toàn bộ; Tap "Send Email" → mở native email app với **To:** support@languoso.ai / **Subject:** Subscription Support - Languoso / **Body:** nội dung user nhập + khối metadata tự inject (User ID, Email, App version, Device/iOS); Khi app resume foreground → navigate về Settings + toast "Message sent" | Send Email dùng mailto: không gọi API backend. Metadata tự inject vào cuối body, user edit/xóa được. Toast hiện khi app resume sau khi đã mở mailto. | [Link UI](https://www.figma.com/design/z5SQsmpD6Sm5FNMWhuZNSK/ios-IIP506?node-id=7065-6361) | 05 Jun 2026 |

---

## Non-functional Requirement

### 6.1. Key remote bật/tắt

| Parameter Name | Data Type | Default Value | Description |
|---|---|---|---|
| setting_funnelfox_activation | Boolean | true | Bật/tắt toàn bộ flow FunnelFox Email Activation trong Settings |

### 6.2. Mail content config

| Parameter Name | Data Type | Default Value | Description |
|---|---|---|---|
| subscription_support_mail | JSON | `{"to":"support@languoso.ai","subject":"Subscription Support - Languoso","body_prefill":"Please support me with: ","metadata_fields":["userId","email","appVersion","deviceModel","osVersion"]}` | Cấu hình nội dung mailto Subscription Support. body_prefill là text gợi ý pre-fill, user edit được. metadata_fields là danh sách field tự inject vào cuối body. |
