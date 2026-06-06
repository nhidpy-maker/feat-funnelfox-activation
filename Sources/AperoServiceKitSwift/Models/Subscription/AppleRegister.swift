import Foundation

// MARK: - Apple Register (đăng ký giao dịch StoreKit — §15)

/// Body của `POST /subscriptions/apple/register`.
///
/// Gửi `originalTransactionId` lấy từ StoreKit (StoreKit 2: `Transaction.originalID`,
/// StoreKit 1: `transaction.original?.transactionIdentifier`) để backend gắn giao dịch
/// Apple vào **thiết bị hiện tại** (deviceId lấy từ token). Sau khi Apple verify được
/// giao dịch, khối `apple` trong `GET /subscriptions/current` mới bật `hasActiveSub: true`.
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
/// `GET /subscriptions/current` (`apple.hasActiveSub` / `apple.subscription`).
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
