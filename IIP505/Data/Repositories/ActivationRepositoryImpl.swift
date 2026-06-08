import Foundation
import AperoServiceKitSwift

nonisolated struct ActivationRepositoryImpl: ActivationRepository {
    private let tokenStore: TokenStore
    private let baseURL: URL

    init(tokenStore: TokenStore, baseURL: URL = SDKContainer.baseURL) {
        self.tokenStore = tokenStore
        self.baseURL = baseURL
    }

    func activateWithEmail(_ email: String) async throws {
        let url = baseURL.appendingPathComponent("auth/funnelfox/activate")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let bundleId = Bundle.main.bundleIdentifier {
            request.setValue(bundleId, forHTTPHeaderField: "x-api-bundleid")
        }
        if let token = TokenStorage.load()?.accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(["email": email])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ActivationError.network
        }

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
            await tokenStore.update(access: parsed.data.accessToken, refresh: parsed.data.refreshToken)
            return
        }

        // Map HTTP error → domain error
        struct ErrorWrapper: Decodable {
            let error: Inner?
            struct Inner: Decodable { let code: String? }
        }
        let code = (try? JSONDecoder().decode(ErrorWrapper.self, from: data))?.error?.code
        switch (http.statusCode, code) {
        case (_, "EMAIL_NOT_FOUND"), (404, _):
            throw ActivationError.emailNotFound
        case (_, "ALREADY_ACTIVATED"), (409, _):
            throw ActivationError.alreadyActivated
        default:
            throw ActivationError.network
        }
    }
}
