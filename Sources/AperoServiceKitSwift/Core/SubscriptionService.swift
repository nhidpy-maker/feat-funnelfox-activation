import Foundation

/// Service phụ trách `/subscriptions/*` endpoints — luồng định danh email FunnelFox/Stripe (§13)
/// và đọc trạng thái gói hiện tại (§15).
///
/// Cả hai endpoint đều **yêu cầu auth** — `Authorization: Bearer` được `HTTPClient` tự inject
/// từ `tokenStore`.
public actor SubscriptionService {

    private let http: HTTPClient
    private let encoder: JSONEncoder

    init(http: HTTPClient) {
        self.http = http
        self.encoder = JSONEncoder()
    }

    /// `POST /subscriptions/stripe/register` — định danh email đã mua gói trên funnel (§13.4).
    ///
    /// - `response.user != nil` ⇔ định danh thành công: gói đã mua được gắn vào tài khoản,
    ///   email set cho máy (mỗi email chỉ định danh được 1 device).
    /// - `response.user == nil` ⇔ email chưa nhận diện được (chưa thanh toán xong / thuộc tài
    ///   khoản khác). Server vẫn trả `201` — không ném lỗi; caller thử lại sau và (theo flow
    ///   Settings) có thể lưu email vào profile qua `AuthService.updateProfile(.init(email:))`.
    ///
    /// Throws:
    /// - `.api(409, "ERR111", ...)` — thiết bị đã có sub đang hoạt động, **hoặc** email đã được
    ///   định danh cho một thiết bị khác.
    /// - `.api(400, "ERR16", ...)` — email sai định dạng / thiếu.
    public func stripeRegister(email: String) async throws -> StripeRegisterResponse {
        let body = try encodeBody(StripeRegisterRequest(email: email))
        let endpoint = Endpoint(path: "subscriptions/stripe/register", method: .post, body: body)
        return try await http.sendUnwrapped(endpoint, decode: StripeRegisterResponse.self)
    }

    /// `POST /subscriptions/apple/register` — đăng ký giao dịch StoreKit cho thiết bị hiện tại (§15).
    ///
    /// ⚠️ **DEPRECATED (changelog 2026-06-06):** không còn cần để `current()` thấy Apple sub.
    /// Thay vào đó mobile **phải gắn `appAccountToken = deviceId`** khi mua IAP qua StoreKit —
    /// webhook Apple→Midas tự định danh sub thuộc thiết bị nào, rồi khối `apple` trong
    /// `current()` tự có dữ liệu (kiểm tra `currentSubscriptions` không rỗng).
    ///
    /// - `response.registered == true` ⇔ server đã ghi nhận giao dịch. Gọi `current()`
    ///   để biết gói có thực sự active không.
    ///
    /// Throws:
    /// - `.api(400, "ERR16", ...)` — thiếu/không hợp lệ `originalTransactionId`.
    @available(*, deprecated, message: "Không còn cần để /current thấy Apple sub. Gắn appAccountToken = deviceId khi mua IAP qua StoreKit; webhook Apple→Midas tự định danh. Xem changelog 2026-06-06.")
    @discardableResult
    public func appleRegister(
        originalTransactionId: String,
        appleProductId: String? = nil
    ) async throws -> AppleRegisterResponse {
        let body = try encodeBody(
            AppleRegisterRequest(originalTransactionId: originalTransactionId, appleProductId: appleProductId)
        )
        let endpoint = Endpoint(path: "subscriptions/apple/register", method: .post, body: body)
        return try await http.sendUnwrapped(endpoint, decode: AppleRegisterResponse.self)
    }

    /// `GET /subscriptions/current` — trạng thái subscription hiện tại của cả Apple + Stripe (§15).
    ///
    /// Dùng `CurrentSubscription.isActive` để bật/tắt UI Pro.
    public func current() async throws -> CurrentSubscription {
        let endpoint = Endpoint(path: "subscriptions/current", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: CurrentSubscription.self)
    }

    private func encodeBody<T: Encodable>(_ body: T) throws -> Data {
        do {
            return try encoder.encode(body)
        } catch {
            throw ApeError.encodingFailed(underlying: error)
        }
    }
}
