//
//  SDKContainer.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation
import AperoServiceKitSwift
import FactoryKit
import OSLog

// Khởi tạo ApeClient singleton với baseURL DEV + bundleId.
// Khi đổi sang môi trường khác (staging/prod) thì sửa baseURL ở đây.
nonisolated enum SDKContainer {
    static let baseURL = URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/")!

    static func makeClient(tokenStore: TokenStore) -> ApeClient {
        let config = ApeConfig(
            appName: Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
            baseURL: baseURL,
            bundleId: Bundle.main.bundleIdentifier,
            tokenStore: tokenStore,
            tokenRefresher: makeTokenRefresher(tokenStore: tokenStore)
        )
        return ApeClient(config: config)
    }

    // SDK gọi closure này khi ERR108 (access token expired).
    // Tự gọi /auth/refresh và persist token mới vào Keychain để giữ đồng bộ
    // giữa TokenStore (RAM) và TokenStorage (Keychain) qua các lần launch.
    //
    // Nếu refresh token cũng đã hết hạn / bị revoke (refresh trả 401/403) thì
    // fallback đăng nhập ẩn danh lại theo deviceId (login không cần user thao tác)
    // để phục hồi ngay trong phiên — SDK sẽ tự retry request gốc với token mới.
    // Chỉ khi cả re-login cũng fail mới clear token (RAM + Keychain) và bubble lỗi.
    private static func makeTokenRefresher(tokenStore: TokenStore) -> TokenRefresher {
        let refreshURL = baseURL.appendingPathComponent("auth/refresh")
        let bundleId = Bundle.main.bundleIdentifier

        return { refreshToken in
            var request = URLRequest(url: refreshURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(refreshToken)", forHTTPHeaderField: "Authorization")
            if let bundleId {
                request.setValue(bundleId, forHTTPHeaderField: "x-api-bundleid")
            }

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }

            // (1) Refresh thành công → persist token mới, đồng bộ Keychain.
            if (200..<300).contains(http.statusCode) {
                struct Wrapper: Decodable {
                    let data: Inner
                    struct Inner: Decodable {
                        let accessToken: String
                        let refreshToken: String
                    }
                }
                let parsed = try JSONDecoder().decode(Wrapper.self, from: data)
                TokenStorage.save(access: parsed.data.accessToken, refresh: parsed.data.refreshToken)
                return (accessToken: parsed.data.accessToken, refreshToken: parsed.data.refreshToken)
            }

            // (2) Lỗi tạm thời (5xx / mạng…) — refresh token có thể vẫn còn sống.
            // KHÔNG xóa token, bubble lỗi để request gốc fail và thử lại sau.
            guard http.statusCode == 401 || http.statusCode == 403 else {
                throw URLError(.badServerResponse)
            }

            // (3) Refresh token đã hết hạn / bị revoke → fallback re-login ẩn danh.
            AppLogger.network.info(
                "Refresh token rejected (\(http.statusCode, privacy: .public)) — re-logging in anonymously"
            )
            TokenStorage.clear()

            do {
                let sdk = Container.shared.apeClient()
                let deviceId = DeviceIdProvider.getDeviceId()
                // login(deviceId:) chạy qua sendUnwrappedNoAuthRetry → không đệ quy
                // với closure này, và tự cập nhật TokenStore (RAM) khi thành công.
                let resp = try await sdk.auth.login(deviceId: deviceId)
                TokenStorage.save(access: resp.accessToken, refresh: resp.refreshToken)
                return (accessToken: resp.accessToken, refreshToken: resp.refreshToken)
            } catch {
                // (4) Re-login cũng thất bại → clear token RAM để không lặp 401 vô ích
                // trong phiên; lần mở app sau silentLogin sẽ tự login lại từ đầu.
                await tokenStore.clear()
                AppLogger.network.error(
                    "Anonymous re-login failed: \(String(describing: error), privacy: .public)"
                )
                throw URLError(.userAuthenticationRequired)
            }
        }
    }
}
