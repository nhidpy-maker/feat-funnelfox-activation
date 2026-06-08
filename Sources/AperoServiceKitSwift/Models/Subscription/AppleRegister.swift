import Foundation

// MARK: - Apple Register (đăng ký giao dịch StoreKit — §15)

/// Body của `POST /subscriptions/apple/register`.
///
/// ⚠️ **DEPRECATED (changelog 2026-06-06):** không còn cần để `GET /subscriptions/current`
/// thấy Apple sub. Thay vào đó mobile **phải gắn `appAccountToken = deviceId`** khi mua IAP
/// qua StoreKit — webhook Apple→Midas tự định danh sub thuộc thiết bị nào. Type được giữ lại
/// để tương thích ngược.
public struct AppleRegisterRequest: Codable, Sendable, Equatable {
    /// Mã giao dịch gốc của Apple — giữ nguyên qua mọi lần auto-renew/restore. Bắt buộc.
    public let originalTransactionId: String
    /// Product id của gói (vd `"vn.apero.app.weekly"`). Optional — server bỏ qua nếu không có.
    public let appleProductId: String?

    public init(originalTransactionId: String, appleProductId: String? = nil) {
        self.originalTransactionId = originalTransactionId
        self.appleProductId = appleProductId
    }
}

/// Response data của `POST /subscriptions/apple/register`.
///
/// Server trả `201` với `registered: true` khi đã nhận đăng ký. Lưu ý: `registered` chỉ
/// xác nhận server **ghi nhận** giao dịch — gói có active hay không phải đọc từ
/// `GET /subscriptions/current` (kiểm tra `apple.currentSubscriptions` không rỗng).
public struct AppleRegisterResponse: Codable, Sendable, Equatable {
    /// `true` ⇔ server đã ghi nhận giao dịch cho thiết bị.
    public let registered: Bool
    /// Echo lại `originalTransactionId` vừa đăng ký.
    public let originalTransactionId: String?

    public init(registered: Bool, originalTransactionId: String? = nil) {
        self.registered = registered
        self.originalTransactionId = originalTransactionId
    }
}
