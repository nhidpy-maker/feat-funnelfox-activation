import XCTest
@testable import AperoServiceKitSwift

final class AperoServiceKitSwiftTests: XCTestCase {

    func testConfigBuildsDefaultHeaders() {
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["X-Tenant": "abc"]
        )
        let headers = config.buildHeaders()
        XCTAssertEqual(headers["App-name"], "UnitTest")
        XCTAssertEqual(headers["X-Tenant"], "abc")
        XCTAssertEqual(headers["Content-Type"], "application/json")
        XCTAssertEqual(headers["Accept"], "application/json")
    }

    func testAppNameHeaderKeyCustom() {
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            appNameHeaderKey: "X-App-Name"
        )
        let headers = config.buildHeaders()
        XCTAssertEqual(headers["X-App-Name"], "UnitTest")
        XCTAssertNil(headers["App-name"])
    }

    func testBundleIdHeaderInjection() {
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            bundleId: "vn.apero.MyApp"
        )
        let headers = config.buildHeaders()
        XCTAssertEqual(headers["x-api-bundleid"], "vn.apero.MyApp")
    }

    func testCustomHeaderOverridesDefault() {
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["App-name": "Overridden"]
        )
        let headers = config.buildHeaders()
        XCTAssertEqual(headers["App-name"], "Overridden")
    }

    func testCustomOnlyHeaderModeDropsDefaults() {
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            bundleId: "vn.apero.MyApp",
            customHeaders: ["x-api-signature": "abc", "x-api-bundleid": "id.app"],
            headerMode: .customOnly
        )
        let headers = config.buildHeaders()
        // Default headers must NOT exist in customOnly mode
        XCTAssertNil(headers["Content-Type"])
        XCTAssertNil(headers["Accept"])
        XCTAssertNil(headers["App-name"])
        // bundleId injection cũng phải bị bỏ qua trong customOnly
        XCTAssertEqual(headers["x-api-bundleid"], "id.app")
        XCTAssertEqual(headers["x-api-signature"], "abc")
    }

    func testTimestampHeaderInjection() {
        let tsConfig = TimestampConfig(path: "api/timestamp")
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            timestampConfig: tsConfig
        )
        let headers = config.buildHeaders(timestamp: 1234567890)
        XCTAssertEqual(headers["x-api-timestamp"], "1234567890")
    }

    func testTimestampHeaderNotInjectedWhenConfigNil() {
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!
        )
        // Even passing a timestamp, SDK shouldn't inject if config nil
        let headers = config.buildHeaders(timestamp: 999)
        XCTAssertNil(headers["x-api-timestamp"])
    }

    func testDefaultTimestampParserHandlesNoticaSchema() throws {
        let json = #"{"data":{"timestamp":1700000000000},"timestamp":"1700000000000","path":"/api/timestamp"}"#
        let ts = try TimestampConfig.defaultParser(Data(json.utf8))
        XCTAssertEqual(ts, 1700000000000)
    }

    func testCallerCanOverrideInjectedTimestamp() {
        let tsConfig = TimestampConfig(path: "api/timestamp")
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["x-api-timestamp": "manual-override"],
            timestampConfig: tsConfig
        )
        let headers = config.buildHeaders(timestamp: 1234567890)
        // customHeaders takes precedence over auto-injected timestamp
        XCTAssertEqual(headers["x-api-timestamp"], "manual-override")
    }

    func testExtraHeadersOverrideEverything() {
        let tsConfig = TimestampConfig(path: "api/timestamp")
        let config = ApeConfig(
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            bundleId: "id.app",
            customHeaders: ["App-name": "FromCustom"],
            timestampConfig: tsConfig
        )
        let headers = config.buildHeaders(
            extra: ["App-name": "FromExtra", "x-api-bundleid": "extra.id"],
            timestamp: 42
        )
        XCTAssertEqual(headers["App-name"], "FromExtra")
        XCTAssertEqual(headers["x-api-bundleid"], "extra.id")
    }
}
