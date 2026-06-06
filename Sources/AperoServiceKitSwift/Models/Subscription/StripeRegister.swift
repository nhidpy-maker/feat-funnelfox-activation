import Foundation

// MARK: - Stripe Register (định danh email — §13.4)

/// Body của `POST /subscriptions/stripe/register`.
///
/// Gửi email người dùng đã dùng khi mua gói trên funnel (FunnelFox/Stripe) để
/// định danh tài khoản trên máy. Xem [§13.4] trong `docs/MOBILE_API_INTEGRATION_v2.md`.
public struct StripeRegisterRequest: Codable, Sendable, Equatable {
    public let email: String

    public init(email: String) {
        self.email = email
    }
}

/// Response data của `POST /subscriptions/stripe/register`.
///
/// Từ 2026-06-05 server **bỏ field `synced`** (merge onboarding đã tắt) — `data` chỉ còn `user`.
/// - `user != nil` ⇔ định danh thành công (gói đã mua được gắn vào tài khoản; email set cho máy).
/// - `user == nil` ⇔ email chưa nhận diện được (chưa thanh toán xong / thuộc tài khoản khác).
///   Server vẫn trả `201` (không ném lỗi) — caller coi như chưa nhận diện, thử lại sau.
public struct StripeRegisterResponse: Codable, Sendable, Equatable {
    /// Bản ghi user phía Midas. `nil` khi chưa nhận diện được email.
    public let user: StripeRegisterUser?

    /// Tiện ích: `true` ⇔ `user != nil` (đã định danh thành công).
    public var isIdentified: Bool { user != nil }

    public init(user: StripeRegisterUser?) {
        self.user = user
    }
}

/// Bản ghi user phía Midas trả trong `StripeRegisterResponse.user`.
public struct StripeRegisterUser: Codable, Sendable, Equatable {
    /// ID user trong Midas.
    public let id: String
    /// `userId` của tài khoản app (trùng `id` user trong DB business).
    public let externalUserId: String?
    /// Stripe customer id (dạng `cus_...`); `nil` nếu chưa có giao dịch Stripe.
    public let externalPSPUserId: String?
    /// Email đã gắn.
    public let email: String?
    /// User ẩn (chưa bind thiết bị thật) hay không.
    public let isShadow: Bool?
    /// Gói tham chiếu (nếu có).
    public let packageId: String?
    /// Thời điểm tạo (ISO 8601).
    public let createdAt: String?
    /// Thời điểm cập nhật (ISO 8601).
    public let updatedAt: String?

    public init(
        id: String,
        externalUserId: String? = nil,
        externalPSPUserId: String? = nil,
        email: String? = nil,
        isShadow: Bool? = nil,
        packageId: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) {
        self.id = id
        self.externalUserId = externalUserId
        self.externalPSPUserId = externalPSPUserId
        self.email = email
        self.isShadow = isShadow
        self.packageId = packageId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
