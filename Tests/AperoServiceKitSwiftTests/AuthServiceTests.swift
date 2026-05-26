import XCTest
@testable import AperoServiceKitSwift

final class AuthServiceTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    private func makeHTTP(tokenStore: TokenStore = TokenStore()) -> HTTPClient {
        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
        )
        return HTTPClient(config: config)
    }

    func testLoginUpdatesTokenStore() async throws {
        let tokenStore = TokenStore()
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/login")
            XCTAssertEqual(req.httpMethod, "POST")
            let body = #"""
            {"statusCode":200,"data":{"accessToken":"a1","refreshToken":"r1","user":{
              "id":"u1","deviceId":"d1","displayName":null,"nativeLocale":null,
              "targetLanguageId":null,"currentLevelId":null,"onboardingCompletedAt":null,
              "isActive":true,"createdAt":"2026-05-19T00:00:00.000Z"
            }}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: tokenStore)
        let auth = AuthService(http: http)
        let resp = try await auth.login(deviceId: "d1")
        XCTAssertEqual(resp.accessToken, "a1")
        XCTAssertEqual(resp.user.id, "u1")
        let storedAccess = await tokenStore.accessToken
        let storedRefresh = await tokenStore.refreshToken
        XCTAssertEqual(storedAccess, "a1")
        XCTAssertEqual(storedRefresh, "r1")
    }

    func testRefreshUsesRefreshTokenInHeader() async throws {
        let tokenStore = TokenStore(accessToken: "old-a", refreshToken: "r-1")
        var capturedAuth: String?
        MockURLProtocol.responder = { req in
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            let body = #"""
            {"statusCode":200,"data":{"accessToken":"a2","refreshToken":"r2"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: tokenStore)
        let auth = AuthService(http: http)
        let resp = try await auth.refresh()
        XCTAssertEqual(capturedAuth, "Bearer r-1")
        XCTAssertEqual(resp.accessToken, "a2")
        let storedAccess = await tokenStore.accessToken
        XCTAssertEqual(storedAccess, "a2")
    }

    func testRefreshThrowsUnauthorizedWhenNoRefreshToken() async throws {
        let tokenStore = TokenStore()
        let http = makeHTTP(tokenStore: tokenStore)
        let auth = AuthService(http: http)
        do {
            _ = try await auth.refresh()
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .unauthorized = error else {
                XCTFail("Expected .unauthorized, got \(error)")
                return
            }
        }
    }

    func testMeReturnsUser() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/me")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":{
              "id":"u1","deviceId":"d1","displayName":"Test User","nativeLocale":"vi",
              "targetLanguageId":"en","currentLevelId":"A2","onboardingCompletedAt":"2026-05-01T00:00:00.000Z",
              "isActive":true,"createdAt":"2026-01-01T00:00:00.000Z"
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        let user = try await auth.me()
        XCTAssertEqual(user.id, "u1")
        XCTAssertEqual(user.displayName, "Test User")
        XCTAssertEqual(user.nativeLocale, "vi")
        XCTAssertTrue(user.isActive)
    }

    func testUpdateProfileSendsPatchWithOnlyProvidedFields() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/me")
            XCTAssertEqual(req.httpMethod, "PATCH")
            capturedBody = req.httpBody ?? req.httpBodyStream.flatMap { stream -> Data? in
                stream.open()
                defer { stream.close() }
                var data = Data()
                var buffer = [UInt8](repeating: 0, count: 1024)
                while stream.hasBytesAvailable {
                    let read = stream.read(&buffer, maxLength: buffer.count)
                    if read <= 0 { break }
                    data.append(buffer, count: read)
                }
                return data
            }
            let body = #"""
            {"statusCode":200,"data":{
              "id":"u1","deviceId":"d1","displayName":"Nguyen Van A","nativeLocale":"vi",
              "targetLanguageId":null,"currentLevelId":null,"onboardingCompletedAt":null,
              "isActive":true,"createdAt":"2026-01-01T00:00:00.000Z",
              "email":"a@example.com","avatar":null,"timezone":"Asia/Ho_Chi_Minh",
              "updatedAt":"2026-05-26T08:00:00.000Z"
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        let user = try await auth.updateProfile(
            UpdateProfileRequest(displayName: "Nguyen Van A", timezone: "Asia/Ho_Chi_Minh")
        )
        XCTAssertEqual(user.displayName, "Nguyen Van A")
        XCTAssertEqual(user.timezone, "Asia/Ho_Chi_Minh")
        XCTAssertEqual(user.email, "a@example.com")

        let json = try XCTUnwrap(
            (capturedBody.flatMap { try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        )
        XCTAssertEqual(json["displayName"] as? String, "Nguyen Van A")
        XCTAssertEqual(json["timezone"] as? String, "Asia/Ho_Chi_Minh")
        XCTAssertNil(json["email"], "nil fields phải bị omit, không encode thành null")
        XCTAssertNil(json["avatar"])
        XCTAssertNil(json["nativeLocale"])
        XCTAssertEqual(json.count, 2)
    }

    func testUpdateProfileLocaleInvalidThrowsERR16() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":400,"message":"nativeLocale must be one of the allowed values",
             "errorCode":"ERR16","timestamp":"2026-05-26T08:00:00.000Z","path":"/api/v1/auth/me"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        do {
            _ = try await auth.updateProfile(UpdateProfileRequest(nativeLocale: "xx"))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 400)
            XCTAssertEqual(errorCode, "ERR16")
        }
    }

    func testUpdateProfileEmailConflictThrowsERR111() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":409,"message":"Email already exists",
             "errorCode":"ERR111","timestamp":"2026-05-26T08:00:00.000Z","path":"/api/v1/auth/me"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 409, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        do {
            _ = try await auth.updateProfile(UpdateProfileRequest(email: "dup@example.com"))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 409)
            XCTAssertEqual(errorCode, "ERR111")
        }
    }

    func testLogout() async throws {
        var capturedMethod: String?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/logout")
            capturedMethod = req.httpMethod
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        try await auth.logout()
        XCTAssertEqual(capturedMethod, "POST")
    }
}
