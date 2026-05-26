import Foundation

/// Thread-safe store cho access + refresh token.
///
/// SDK chỉ giữ token trong RAM. App host chịu trách nhiệm persist
/// (Keychain / UserDefaults / etc.) và inject lại khi khởi động qua
/// `update(access:refresh:)`.
///
/// Sau `login` / `refresh` thành công, `AuthService` tự gọi `update(...)`.
/// Sau `logout` hoặc khi nhận `.unauthorized`, caller nên gọi `clear()`.
public actor TokenStore {
    public private(set) var accessToken: String?
    public private(set) var refreshToken: String?

    public init(accessToken: String? = nil, refreshToken: String? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }

    public func update(access: String?, refresh: String?) {
        self.accessToken = access
        self.refreshToken = refresh
    }

    public func clear() {
        self.accessToken = nil
        self.refreshToken = nil
    }
}
