import Foundation

/// Service phụ trách `/auth/*` endpoints.
///
/// `login` và `refresh` đều **tự cập nhật** `ApeConfig.tokenStore` khi thành công.
/// Cả hai đều chạy qua `HTTPClient.sendUnwrappedNoAuthRetry` để tránh đệ quy
/// với `tokenRefresher` (nếu caller-supplied closure gọi `AuthService.refresh`).
public actor AuthService {

    private let http: HTTPClient
    private let encoder: JSONEncoder

    init(http: HTTPClient) {
        self.http = http
        self.encoder = JSONEncoder()
    }

    /// `POST /auth/login`. No auth required.
    /// Trả `LoginResponse` và cập nhật `tokenStore` (access + refresh).
    public func login(deviceId: String) async throws -> LoginResponse {
        let body = try encodeBody(LoginRequest(deviceId: deviceId))
        let endpoint = Endpoint(path: "auth/login", method: .post, body: body)
        let resp: LoginResponse = try await http.sendUnwrappedNoAuthRetry(
            endpoint, decode: LoginResponse.self
        )
        await http.config.tokenStore.update(
            access: resp.accessToken,
            refresh: resp.refreshToken
        )
        return resp
    }

    /// `POST /auth/refresh`. Authorization header sẽ chứa `refreshToken` (override).
    /// Trả `RefreshResponse` và cập nhật `tokenStore` (access + refresh mới).
    ///
    /// Throws `.api(401, "ERR108"/"ERR109", ...)` hoặc `.unauthorized(...)` nếu refresh fail —
    /// caller phải clear token & redirect login.
    public func refresh() async throws -> RefreshResponse {
        guard let refreshToken = await http.config.tokenStore.refreshToken else {
            throw ApeError.unauthorized(errorCode: ApeErrorCode.ERR15.rawValue)
        }
        let endpoint = Endpoint(
            path: "auth/refresh",
            method: .post,
            body: nil,
            extraHeaders: ["Authorization": "Bearer \(refreshToken)"]
        )
        let resp: RefreshResponse = try await http.sendUnwrappedNoAuthRetry(
            endpoint, decode: RefreshResponse.self
        )
        await http.config.tokenStore.update(
            access: resp.accessToken,
            refresh: resp.refreshToken
        )
        return resp
    }

    /// `GET /auth/me` — full user profile.
    ///
    /// Trả full `User` bao gồm `onboardingData`, `learningPath`, `weeklyLessonsCompleted`,
    /// `lwRequired`, ... Các field này nil nếu user chưa hoàn tất onboarding.
    public func me() async throws -> User {
        let endpoint = Endpoint(path: "auth/me", method: .get)
        return try await http.sendUnwrapped(endpoint, decode: User.self)
    }

    /// `PATCH /auth/me` — cập nhật profile của user đang đăng nhập.
    ///
    /// Chỉ các field non-nil trong `UpdateProfileRequest` được gửi đi; field bỏ
    /// qua sẽ giữ nguyên giá trị cũ ở server. Trả về `User` đã update.
    ///
    /// Lỗi thường gặp:
    /// - `400 ERR16` — `nativeLocale` không hợp lệ.
    /// - `409 ERR111` — `email` đã tồn tại.
    /// - `401 ERR15` / `ERR108` — token thiếu hoặc hết hạn.
    public func updateProfile(_ request: UpdateProfileRequest) async throws -> User {
        let body = try encodeBody(request)
        let endpoint = Endpoint(path: "auth/me", method: .patch, body: body)
        return try await http.sendUnwrapped(endpoint, decode: User.self)
    }

    /// `POST /auth/logout`. Caller nên `await http.config.tokenStore.clear()` sau khi thành công.
    public func logout() async throws {
        let endpoint = Endpoint(path: "auth/logout", method: .post)
        _ = try await http.sendRaw(endpoint)
    }

    private func encodeBody<T: Encodable>(_ body: T) throws -> Data {
        do {
            return try encoder.encode(body)
        } catch {
            throw ApeError.encodingFailed(underlying: error)
        }
    }
}
