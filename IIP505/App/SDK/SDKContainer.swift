//
//  SDKContainer.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation
import AperoServiceKitSwift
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
            tokenRefresher: makeTokenRefresher()
        )
        return ApeClient(config: config)
    }

    // SDK gọi closure này khi ERR108 (access token expired).
    // Tự gọi /auth/refresh và persist token mới vào Keychain để giữ đồng bộ
    // giữa TokenStore (RAM) và TokenStorage (Keychain) qua các lần launch.
    private static func makeTokenRefresher() -> TokenRefresher {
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

            guard (200..<300).contains(http.statusCode) else {
                // Refresh token đã hết hạn / bị revoke → clear Keychain để
                // launch sau không hydrate token chết.
                if http.statusCode == 401 || http.statusCode == 403 {
                    TokenStorage.clear()
                }
                throw URLError(.userAuthenticationRequired)
            }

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
    }
}
