import XCTest
@testable import AperoServiceKitSwift

final class TimestampSyncTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    // MARK: - ApeClient.serverTimestamp()

    func testServerTimestampParsesFullEnvelope() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertTrue(req.url!.absoluteString.hasSuffix("/api/timestamp"))
            // Confirm không kèm signature/auth.
            XCTAssertNil(req.value(forHTTPHeaderField: "x-api-signature"))
            XCTAssertNil(req.value(forHTTPHeaderField: "Authorization"))
            let body = #"{"data":{"timestamp":1735632000123,"timestampIso":"2025-01-15T10:30:00.123Z"}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: cfg)
        let st = try await client.serverTimestamp()
        XCTAssertEqual(st.timestamp, 1735632000123)
        XCTAssertEqual(st.timestampIso, "2025-01-15T10:30:00.123Z")
    }

    func testServerTimestampThrowsWhenNotConfigured() async {
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: nil,
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: cfg)
        do {
            _ = try await client.serverTimestamp()
            XCTFail("Expected throw")
        } catch let e as ApeError {
            guard case .invalidURL = e else {
                XCTFail("Expected .invalidURL, got \(e)"); return
            }
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }

    // MARK: - ERR05 auto retry

    func testERR05TriggersTimestampRefreshAndRetry() async throws {
        let counter = Counter()
        MockURLProtocol.responder = { req in
            let path = req.url!.path
            if path.hasSuffix("/api/timestamp") {
                let body = #"{"data":{"timestamp":2000000000000,"timestampIso":"2033-05-18T03:33:20.000Z"}}"#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            }
            // First call → ERR05, second → success.
            let n = counter.next()
            if n == 1 {
                let body = #"{"statusCode":400,"errorCode":"ERR05","message":"Signature expired"}"#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            }
            let body = #"{"statusCode":200,"message":"ok","data":{"value":1}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: cfg)
        struct Inner: Decodable { let value: Int }
        let out: Inner = try await http.sendUnwrapped(
            Endpoint(path: "ping", method: .get), decode: Inner.self
        )
        XCTAssertEqual(out.value, 1)
        XCTAssertEqual(counter.value, 2) // 1 fail + 1 retry success
    }

    func testERR05NoRetryWhenNoTimestampManager() async {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":400,"errorCode":"ERR05","message":"Signature expired"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: nil,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: cfg)
        struct Inner: Decodable { let value: Int }
        do {
            _ = try await http.sendUnwrapped(
                Endpoint(path: "ping", method: .get), decode: Inner.self
            )
            XCTFail("Expected throw")
        } catch let e as ApeError {
            guard case .api(_, let code, _, _) = e, code == "ERR05" else {
                XCTFail("Expected ERR05, got \(e)"); return
            }
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }

    // MARK: - Offset behavior

    /// Sau khi sync với giờ server tương lai cố định, `currentTimestamp()` phải ≈ giờ server
    /// (giờ máy + offset), lớn hơn hẳn giờ máy hiện tại.
    func testCurrentTimestampUsesServerOffset() async throws {
        let serverTs = 2_000_000_000_000 // ~2033, xa giờ máy hiện tại
        MockURLProtocol.responder = { req in
            let body = #"{"data":{"timestamp":2000000000000,"timestampIso":"2033-05-18T03:33:20.000Z"}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: cfg)
        _ = try await client.serverTimestamp() // sync offset
        let ts = await client.currentTimestamp()
        XCTAssertNotNil(ts)
        // ≈ serverTs trong dung sai (network+exec), nhưng phải >> giờ máy thật.
        XCTAssertEqual(Double(ts!), Double(serverTs), accuracy: 2000)
    }

    /// Chứng minh timestamp KHÔNG còn đóng băng: hai lần đọc cách nhau một khoảng thời gian
    /// phải tăng dần (tự trôi theo đồng hồ máy).
    func testCurrentTimestampAdvancesOverTime() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"data":{"timestamp":2000000000000,"timestampIso":"2033-05-18T03:33:20.000Z"}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: cfg)
        _ = try await client.serverTimestamp() // sync offset
        let first = await client.currentTimestamp()
        try await Task.sleep(nanoseconds: 50_000_000) // 50ms
        let second = await client.currentTimestamp()
        XCTAssertNotNil(first)
        XCTAssertNotNil(second)
        XCTAssertGreaterThan(second!, first!)
    }

    /// Chưa sync được (endpoint timestamp fail) → fallback giờ máy thuần, không đóng băng.
    func testFallbackToLocalWhenNotSynced() async {
        MockURLProtocol.responder = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (resp, Data("error".utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: TimestampConfig(path: "api/timestamp"),
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: cfg)
        await client.refreshTimestamp() // fail-silent, offset vẫn nil
        let ts = await client.currentTimestamp()
        let localNow = Int(Date().timeIntervalSince1970 * 1000)
        XCTAssertNotNil(ts)
        // ≈ giờ máy hiện tại (offset = 0).
        XCTAssertEqual(Double(ts!), Double(localNow), accuracy: 2000)
    }

    /// `TimestampConfig.url` được dùng verbatim, bỏ qua `baseURL`.
    func testCustomTimestampURLUsedVerbatim() async throws {
        let customURL = URL(string: "https://other-host.example.net/ts-endpoint")!
        let hitCustomURL = LockedFlag()
        MockURLProtocol.responder = { req in
            if req.url?.absoluteString == customURL.absoluteString {
                hitCustomURL.set()
            }
            let body = #"{"data":{"timestamp":2000000000000,"timestampIso":"2033-05-18T03:33:20.000Z"}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let cfg = ApeConfig(
            appName: "T", baseURL: baseURL,
            timestampConfig: TimestampConfig(url: customURL),
            sessionConfiguration: makeMockSessionConfig()
        )
        let client = ApeClient(config: cfg)
        let st = try await client.serverTimestamp()
        XCTAssertEqual(st.timestamp, 2_000_000_000_000)
        XCTAssertTrue(hitCustomURL.value, "Request phải đi tới custom URL, không phải baseURL")
    }
}

private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var _v = false
    var value: Bool { lock.lock(); defer { lock.unlock() }; return _v }
    func set() { lock.lock(); _v = true; lock.unlock() }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var _v: Int = 0
    var value: Int { lock.lock(); defer { lock.unlock() }; return _v }
    func next() -> Int {
        lock.lock(); defer { lock.unlock() }
        _v += 1; return _v
    }
}
