import XCTest
@testable import AperoServiceKitSwift

final class HTTPClientTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    // MARK: - Envelope unwrap

    func testSendUnwrappedSuccess() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":200,"message":"Success","data":{"value":42},"traceId":"abc"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)

        struct Inner: Decodable, Equatable { let value: Int }
        let out: Inner = try await http.sendUnwrapped(
            Endpoint(path: "ping", method: .get), decode: Inner.self
        )
        XCTAssertEqual(out, Inner(value: 42))
    }

    func testSendUnwrappedThrowsWhenDataNil() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":200,"message":"Success","data":null}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)

        struct Inner: Decodable { let value: Int }
        do {
            _ = try await http.sendUnwrapped(
                Endpoint(path: "ping", method: .get), decode: Inner.self
            )
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .decodingFailed = error else {
                XCTFail("Expected .decodingFailed, got \(error)")
                return
            }
        }
    }

    // MARK: - Validation: error envelope

    func testValidateMapsERR108ToApiError() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":401,"message":"Token expired","errorCode":"ERR108","correlationId":"trace-1"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
            // tokenRefresher nil → bubble nguyên si
        )
        let http = HTTPClient(config: config)

        do {
            _ = try await http.sendRaw(Endpoint(path: "x", method: .get))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case let .api(status, code, message, correlationId) = error else {
                XCTFail("Expected .api(...), got \(error)")
                return
            }
            XCTAssertEqual(status, 401)
            XCTAssertEqual(code, "ERR108")
            XCTAssertEqual(message, "Token expired")
            XCTAssertEqual(correlationId, "trace-1")
        }
    }

    func testValidateMapsERR15ToUnauthorized() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":401,"errorCode":"ERR15"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)
        do {
            _ = try await http.sendRaw(Endpoint(path: "x", method: .get))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case let .unauthorized(code) = error else {
                XCTFail("Expected .unauthorized, got \(error)")
                return
            }
            XCTAssertEqual(code, "ERR15")
        }
    }

    func testValidateMapsERR109ToUnauthorized() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":401,"errorCode":"ERR109"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)
        do {
            _ = try await http.sendRaw(Endpoint(path: "x", method: .get))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .unauthorized = error else {
                XCTFail("Expected .unauthorized, got \(error)")
                return
            }
        }
    }

    func testValidateFallbackToServerWhenNoErrorCode() async throws {
        MockURLProtocol.responder = { req in
            let body = "<html>Internal error</html>"
            let resp = HTTPURLResponse(url: req.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)
        do {
            _ = try await http.sendRaw(Endpoint(path: "x", method: .get))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case let .server(status, body) = error else {
                XCTFail("Expected .server, got \(error)")
                return
            }
            XCTAssertEqual(status, 500)
            XCTAssertTrue(body?.contains("Internal error") ?? false)
        }
    }

    // MARK: - Headers — Authorization, signature, bundleId

    func testRequestCarriesAuthorizationFromTokenStore() async throws {
        let tokenStore = TokenStore(accessToken: "access-xyz", refreshToken: "r-xyz")
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            bundleId: "vn.apero.test",
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
        )
        var capturedAuth: String?
        var capturedBundle: String?
        var capturedAppName: String?
        MockURLProtocol.responder = { req in
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            capturedBundle = req.value(forHTTPHeaderField: "x-api-bundleid")
            capturedAppName = req.value(forHTTPHeaderField: "App-name")
            let body = #"{"statusCode":200,"data":{}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = HTTPClient(config: config)
        _ = try await http.sendRaw(Endpoint(path: "x", method: .get))

        XCTAssertEqual(capturedAuth, "Bearer access-xyz")
        XCTAssertEqual(capturedBundle, "vn.apero.test")
        XCTAssertEqual(capturedAppName, "Test")
    }

    func testRequestOmitsAuthorizationWhenTokenStoreEmpty() async throws {
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        var capturedAuth: String?
        MockURLProtocol.responder = { req in
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            let body = #"{"statusCode":200,"data":{}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = HTTPClient(config: config)
        _ = try await http.sendRaw(Endpoint(path: "x", method: .get))

        XCTAssertNil(capturedAuth)
    }

    func testSignatureProviderInvokedWithMethodPathBodyTimestamp() async throws {
        let signatureWasCalled = LockedBox<(method: String, path: String, hasBody: Bool, timestamp: Int)?>(nil)
        let tsConfig = TimestampConfig(path: "ignored")
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            timestampConfig: tsConfig,
            sessionConfiguration: makeMockSessionConfig(),
            signatureProvider: { method, path, body, ts in
                signatureWasCalled.set((method, path, body != nil, ts))
                return "sig-\(method)-\(ts)"
            }
        )
        var capturedSig: String?
        MockURLProtocol.responder = { req in
            capturedSig = req.value(forHTTPHeaderField: "x-api-signature")
            let body = #"{"statusCode":200,"data":{}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = HTTPClient(config: config)
        _ = try await http.sendRaw(
            Endpoint(path: "auth/login", method: .post, body: Data("hello".utf8))
        )

        let captured = signatureWasCalled.value
        XCTAssertNotNil(captured)
        XCTAssertEqual(captured?.method, "POST")
        XCTAssertEqual(captured?.path, "auth/login")
        XCTAssertEqual(captured?.hasBody, true)
        XCTAssertTrue(capturedSig?.hasPrefix("sig-POST-") ?? false)
    }

    // MARK: - Auth retry on 401 ERR108

    func testAuth401RetrySuccess() async throws {
        let tokenStore = TokenStore(accessToken: "old-access", refreshToken: "refresh-1")
        let attemptCounter = LockedBox<Int>(0)
        MockURLProtocol.responder = { req in
            attemptCounter.mutate { $0 += 1 }
            if attemptCounter.value == 1 {
                let body = #"{"statusCode":401,"errorCode":"ERR108"}"#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            } else {
                // Retry phải mang token mới
                XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"), "Bearer new-access")
                let body = #"{"statusCode":200,"data":{"v":1}}"#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            }
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore,
            tokenRefresher: { refresh in
                XCTAssertEqual(refresh, "refresh-1")
                return (accessToken: "new-access", refreshToken: "refresh-2")
            }
        )
        let http = HTTPClient(config: config)
        let data = try await http.sendRaw(Endpoint(path: "me", method: .get))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(json?["statusCode"] as? Int, 200)
        XCTAssertEqual(attemptCounter.value, 2)
        let newAccess = await tokenStore.accessToken
        let newRefresh = await tokenStore.refreshToken
        XCTAssertEqual(newAccess, "new-access")
        XCTAssertEqual(newRefresh, "refresh-2")
    }

    func testAuth401NoRetryWhenERR15() async throws {
        let tokenStore = TokenStore(accessToken: "old-access", refreshToken: "refresh-1")
        let attemptCounter = LockedBox<Int>(0)
        MockURLProtocol.responder = { req in
            attemptCounter.mutate { $0 += 1 }
            let body = #"{"statusCode":401,"errorCode":"ERR15"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore,
            tokenRefresher: { _ in
                XCTFail("Refresher must not be called for ERR15")
                return (accessToken: "x", refreshToken: "y")
            }
        )
        let http = HTTPClient(config: config)
        do {
            _ = try await http.sendRaw(Endpoint(path: "me", method: .get))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .unauthorized = error else {
                XCTFail("Expected .unauthorized, got \(error)")
                return
            }
        }
        XCTAssertEqual(attemptCounter.value, 1)
    }

    func testAuth401NoRetryWhenRefresherNil() async throws {
        let tokenStore = TokenStore(accessToken: "old", refreshToken: "r")
        let attemptCounter = LockedBox<Int>(0)
        MockURLProtocol.responder = { req in
            attemptCounter.mutate { $0 += 1 }
            let body = #"{"statusCode":401,"errorCode":"ERR108"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
            // tokenRefresher nil
        )
        let http = HTTPClient(config: config)
        do {
            _ = try await http.sendRaw(Endpoint(path: "me", method: .get))
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(_, "ERR108", _, _) = error else {
                XCTFail("Expected .api ERR108, got \(error)")
                return
            }
        }
        XCTAssertEqual(attemptCounter.value, 1)
    }

    func testAuth401RetryBubblesRefresherError() async throws {
        let tokenStore = TokenStore(accessToken: "old", refreshToken: "r")
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":401,"errorCode":"ERR108"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        struct RefresherFailure: Error {}
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore,
            tokenRefresher: { _ in throw RefresherFailure() }
        )
        let http = HTTPClient(config: config)
        do {
            _ = try await http.sendRaw(Endpoint(path: "me", method: .get))
            XCTFail("Expected throw")
        } catch is RefresherFailure {
            // ok
        } catch {
            XCTFail("Expected RefresherFailure, got \(error)")
        }
    }

    // MARK: - PUT absolute URL (presigned upload)

    func testPutAbsoluteSendsCorrectContentTypeAndBody() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/upload.mp3?sig=abc&expires=123")!
        var capturedMethod: String?
        var capturedContentType: String?
        var capturedBody: Data?
        var capturedURL: URL?

        MockURLProtocol.responder = { req in
            capturedMethod = req.httpMethod
            capturedContentType = req.value(forHTTPHeaderField: "Content-Type")
            capturedBody = req.httpBody
            capturedURL = req.url
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }

        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)

        let bodyData = Data([0xFF, 0xD8, 0xFF, 0xE0]) // JPEG header
        let response = try await http.putAbsolute(
            url: presignedURL,
            body: bodyData,
            contentType: "audio/mpeg"
        )

        XCTAssertEqual(capturedMethod, "PUT")
        XCTAssertEqual(capturedContentType, "audio/mpeg")
        XCTAssertEqual(capturedBody, bodyData)
        XCTAssertEqual(capturedURL, presignedURL)
        XCTAssertNotNil(response)
    }

    func testPutAbsoluteWithDifferentContentTypes() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/file.pdf?sig=xyz")!
        var capturedContentType: String?

        MockURLProtocol.responder = { req in
            capturedContentType = req.value(forHTTPHeaderField: "Content-Type")
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }

        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)

        let pdfData = Data([0x25, 0x50, 0x44, 0x46]) // %PDF
        _ = try await http.putAbsolute(
            url: presignedURL,
            body: pdfData,
            contentType: "application/pdf"
        )

        XCTAssertEqual(capturedContentType, "application/pdf")
    }

    func testPutAbsoluteWithEmptyBody() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/empty.txt?sig=123")!
        var capturedBody: Data?

        MockURLProtocol.responder = { req in
            capturedBody = req.httpBody
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }

        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)

        _ = try await http.putAbsolute(
            url: presignedURL,
            body: Data(),
            contentType: "text/plain"
        )

        XCTAssertEqual(capturedBody, Data())
    }

    func testPutAbsoluteDoesNotInjectAuthHeaders() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/upload.mp3?sig=abc")!
        var capturedAuth: String?
        var capturedAppName: String?

        MockURLProtocol.responder = { req in
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            capturedAppName = req.value(forHTTPHeaderField: "App-name")
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }

        let tokenStore = TokenStore(accessToken: "secret-token", refreshToken: "r1")
        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
        )
        let http = HTTPClient(config: config)

        _ = try await http.putAbsolute(
            url: presignedURL,
            body: Data([0x01, 0x02]),
            contentType: "audio/mpeg"
        )

        XCTAssertNil(capturedAuth, "putAbsolute must not inject Authorization header")
        XCTAssertNil(capturedAppName, "putAbsolute must not inject App-name header")
    }

    func testPutAbsoluteWithProgressCallback() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/large.bin?sig=abc")!
        var progressValues: [Double] = []

        MockURLProtocol.responder = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }

        let config = ApeConfig(
            appName: "Test", baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)

        let largeData = Data(repeating: 0xAB, count: 1024 * 1024) // 1MB
        _ = try await http.putAbsolute(
            url: presignedURL,
            body: largeData,
            contentType: "application/octet-stream",
            onProgress: { progress in
                progressValues.append(progress)
            }
        )

        XCTAssertFalse(progressValues.isEmpty, "Progress callback should be called")
        if let last = progressValues.last {
            XCTAssertEqual(last, 1.0, accuracy: 0.01, "Final progress should be ~1.0")
        }
    }
}

// MARK: - LockedBox helper

/// Thread-safe wrapper cho test (closure escape vào delegate queue).
final class LockedBox<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var _value: T
    init(_ initial: T) { self._value = initial }
    var value: T { lock.lock(); defer { lock.unlock() }; return _value }
    func set(_ v: T) { lock.lock(); _value = v; lock.unlock() }
    func mutate(_ block: (inout T) -> Void) {
        lock.lock(); block(&_value); lock.unlock()
    }
}
