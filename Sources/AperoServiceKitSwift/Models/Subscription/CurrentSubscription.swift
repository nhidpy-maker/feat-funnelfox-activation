import Foundation

// MARK: - Current Subscription (§15 — GET /subscriptions/current)

/// Trạng thái subscription hiện tại của tất cả provider (Apple + Stripe).
///
/// Xem [§15] trong `docs/MOBILE_API_INTEGRATION_v2.md`. `apple` gắn theo **thiết bị**,
/// `stripe` gắn theo **tài khoản** (chỉ có dữ liệu sau khi định danh email qua
/// `POST /subscriptions/stripe/register`).
///
/// ⚠️ **Breaking (changelog 2026-06-06):** khối `apple` giờ passthrough nguyên response Midas —
/// **cùng shape** với khối `stripe` (`ProviderSubscriptionBlock`). Shape cũ
/// `{hasActiveSub, isFrozen, subscription}` đã bị bỏ. Điều kiện để khối `apple` có dữ liệu:
/// mobile **phải gắn `appAccountToken = deviceId`** khi mua IAP qua StoreKit; sau khi mua,
/// sub hiện khi webhook Apple→Midas ngấm (vài giây).
public struct CurrentSubscription: Codable, Sendable, Equatable {
    public let apple: ProviderSubscriptionBlock?
    public let stripe: ProviderSubscriptionBlock?

    /// FE check "đang có gói" (§15): `apple.currentSubscriptions` **HOẶC**
    /// `stripe.currentSubscriptions` không rỗng.
    public var isActive: Bool {
        !(apple?.currentSubscriptions ?? []).isEmpty
            || !(stripe?.currentSubscriptions ?? []).isEmpty
    }

    public init(apple: ProviderSubscriptionBlock?, stripe: ProviderSubscriptionBlock?) {
        self.apple = apple
        self.stripe = stripe
    }
}

/// Khối subscription passthrough từ Midas — dùng chung cho cả `apple` và `stripe`
/// (cùng shape kể từ changelog 2026-06-06).
public struct ProviderSubscriptionBlock: Codable, Sendable, Equatable {
    /// User phía Midas: `{id, email, externalPSPUserId}`. `nil` khi Midas chưa biết —
    /// khối `stripe`: chưa định danh email; khối `apple`: thiết bị chưa từng có sub
    /// (với `apple`, `email`/`externalPSPUserId` thường `null`).
    public let customer: StripeCustomer?
    /// Toàn bộ subscription (kể cả đã hết hạn/hủy — history).
    public let allSubscriptions: [SubscriptionItem]?
    /// Nhóm theo provider.
    public let byProvider: [SubscriptionProviderGroup]?
    /// **Chỉ các gói đang hoạt động** — FE đọc khối này cho UI.
    public let currentSubscriptions: [SubscriptionItem]?
    /// `true` khi user có nhiều hơn 1 gói đang hoạt động (bất thường).
    public let hasMultipleActiveWarning: Bool?

    public init(
        customer: StripeCustomer? = nil,
        allSubscriptions: [SubscriptionItem]? = nil,
        byProvider: [SubscriptionProviderGroup]? = nil,
        currentSubscriptions: [SubscriptionItem]? = nil,
        hasMultipleActiveWarning: Bool? = nil
    ) {
        self.customer = customer
        self.allSubscriptions = allSubscriptions
        self.byProvider = byProvider
        self.currentSubscriptions = currentSubscriptions
        self.hasMultipleActiveWarning = hasMultipleActiveWarning
    }
}

/// Back-compat: khối `stripe` và `apple` giờ dùng chung `ProviderSubscriptionBlock`.
public typealias StripeSubscriptionBlock = ProviderSubscriptionBlock
/// Back-compat: khối `apple` giờ cùng shape với `stripe` (passthrough Midas).
public typealias AppleSubscriptionBlock = ProviderSubscriptionBlock

/// Khách hàng phía Midas đã định danh.
public struct StripeCustomer: Codable, Sendable, Equatable {
    public let id: String?
    public let email: String?
    /// Stripe customer id (`cus_...`).
    public let externalPSPUserId: String?

    public init(id: String? = nil, email: String? = nil, externalPSPUserId: String? = nil) {
        self.id = id
        self.email = email
        self.externalPSPUserId = externalPSPUserId
    }
}

/// Một nhóm subscription theo provider trong `ProviderSubscriptionBlock.byProvider`.
public struct SubscriptionProviderGroup: Codable, Sendable, Equatable {
    public let provider: String?
    public let subscriptions: [SubscriptionItem]?
    public let currentSubscription: SubscriptionItem?
    public let hasMultipleActive: Bool?

    public init(
        provider: String? = nil,
        subscriptions: [SubscriptionItem]? = nil,
        currentSubscription: SubscriptionItem? = nil,
        hasMultipleActive: Bool? = nil
    ) {
        self.provider = provider
        self.subscriptions = subscriptions
        self.currentSubscription = currentSubscription
        self.hasMultipleActive = hasMultipleActive
    }
}

/// Một subscription item. Object này lặp lại nguyên vẹn ở `allSubscriptions[]`,
/// `byProvider[].subscriptions[]`, `byProvider[].currentSubscription`, `currentSubscriptions[]`.
///
/// Giá tính bằng **cent** (`999` = `$9.99`). Field `metadata` (type chưa xác định) được
/// chủ đích **bỏ** khỏi model để tránh breaking khi shape thay đổi.
public struct SubscriptionItem: Codable, Sendable, Equatable {
    public let id: String?
    public let userId: String?
    public let appName: String?
    public let bundleId: String?
    public let productId: String?
    public let stripePriceId: String?
    public let stripeInvoiceId: String?
    /// Giá tính bằng cent (`999` = `$9.99`).
    public let stripePrice: Int?
    public let stripeOriginalPrice: Int?
    /// Số cent được giảm.
    public let stripeDiscount: Int?
    /// Số tiền thực trả sau discount (cent).
    public let paid: Int?
    /// Trạng thái từ webhook Stripe (vd `ACTIVE`).
    public let status: String?
    public let autoRenew: Bool?
    public let provider: String?
    public let currency: String?
    public let externalId: String?
    public let startAt: String?
    public let expiresAt: String?
    public let cancelledAt: String?
    public let lastEventAt: String?
    public let lastEventId: String?
    public let createdAt: String?
    public let updatedAt: String?
    /// Trạng thái tính lại tại thời điểm đọc (đối chiếu `expiresAt`) — **ưu tiên field này**.
    public let computedStatus: String?
    /// Gói còn hiệu lực ngay lúc gọi API.
    public let isCurrentlyActive: Bool?

    public init(
        id: String? = nil,
        userId: String? = nil,
        appName: String? = nil,
        bundleId: String? = nil,
        productId: String? = nil,
        stripePriceId: String? = nil,
        stripeInvoiceId: String? = nil,
        stripePrice: Int? = nil,
        stripeOriginalPrice: Int? = nil,
        stripeDiscount: Int? = nil,
        paid: Int? = nil,
        status: String? = nil,
        autoRenew: Bool? = nil,
        provider: String? = nil,
        currency: String? = nil,
        externalId: String? = nil,
        startAt: String? = nil,
        expiresAt: String? = nil,
        cancelledAt: String? = nil,
        lastEventAt: String? = nil,
        lastEventId: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil,
        computedStatus: String? = nil,
        isCurrentlyActive: Bool? = nil
    ) {
        self.id = id
        self.userId = userId
        self.appName = appName
        self.bundleId = bundleId
        self.productId = productId
        self.stripePriceId = stripePriceId
        self.stripeInvoiceId = stripeInvoiceId
        self.stripePrice = stripePrice
        self.stripeOriginalPrice = stripeOriginalPrice
        self.stripeDiscount = stripeDiscount
        self.paid = paid
        self.status = status
        self.autoRenew = autoRenew
        self.provider = provider
        self.currency = currency
        self.externalId = externalId
        self.startAt = startAt
        self.expiresAt = expiresAt
        self.cancelledAt = cancelledAt
        self.lastEventAt = lastEventAt
        self.lastEventId = lastEventId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.computedStatus = computedStatus
        self.isCurrentlyActive = isCurrentlyActive
    }

    private enum CodingKeys: String, CodingKey {
        case id, userId, appName, bundleId, productId
        case stripePriceId = "stripe_priceId"
        case stripeInvoiceId = "stripe_invoiceId"
        case stripePrice = "stripe_price"
        case stripeOriginalPrice = "stripe_originalPrice"
        case stripeDiscount = "stripe_discount"
        case paid, status, autoRenew, provider, currency, externalId
        case startAt, expiresAt, cancelledAt, lastEventAt, lastEventId
        case createdAt, updatedAt, computedStatus, isCurrentlyActive
    }
}
