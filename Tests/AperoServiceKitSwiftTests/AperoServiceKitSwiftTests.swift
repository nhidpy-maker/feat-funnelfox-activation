import XCTest
@testable import AperoServiceKitSwift

final class AperoServiceKitSwiftTests: XCTestCase {

    func testConfigBuildsDefaultHeaders() {
        let config = QwenConfig(
            apiKey: "sk-test",
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["X-Tenant": "abc"]
        )
        let headers = config.buildHeaders()
        XCTAssertEqual(headers["Authorization"], "Bearer sk-test")
        XCTAssertEqual(headers["X-App-Name"], "UnitTest")
        XCTAssertEqual(headers["X-Tenant"], "abc")
        XCTAssertEqual(headers["Content-Type"], "application/json")
    }

    func testCustomHeaderOverridesDefault() {
        let config = QwenConfig(
            apiKey: "sk-test",
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["Authorization": "Custom xyz"]
        )
        let headers = config.buildHeaders()
        XCTAssertEqual(headers["Authorization"], "Custom xyz")
    }

    func testChatRequestEncoding() throws {
        let request = ChatCompletionRequest(
            model: "qwen-max",
            messages: [.system("you are helpful"), .user("hi")],
            temperature: 0.7,
            stream: true
        )
        let data = try JSONEncoder().encode(request)
        let json = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )
        XCTAssertEqual(json["model"] as? String, "qwen-max")
        XCTAssertEqual(json["stream"] as? Bool, true)
        XCTAssertEqual(json["temperature"] as? Double, 0.7)
    }

    func testCustomOnlyHeaderModeDropsDefaults() {
        let config = QwenConfig(
            apiKey: "sk-test",
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["x-api-signature": "abc", "x-api-bundleid": "id.app"],
            headerMode: .customOnly
        )
        let headers = config.buildHeaders()
        // Default headers must NOT exist in customOnly mode
        XCTAssertNil(headers["Authorization"])
        XCTAssertNil(headers["X-App-Name"])
        XCTAssertNil(headers["Content-Type"])
        // Custom headers preserved
        XCTAssertEqual(headers["x-api-signature"], "abc")
        XCTAssertEqual(headers["x-api-bundleid"], "id.app")
    }

    func testTimestampHeaderInjection() {
        let tsConfig = TimestampConfig(path: "api/timestamp")
        let config = QwenConfig(
            apiKey: "sk-test",
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            timestampConfig: tsConfig
        )
        let headers = config.buildHeaders(timestamp: 1234567890)
        XCTAssertEqual(headers["x-api-timestamp"], "1234567890")
    }

    func testTimestampHeaderNotInjectedWhenConfigNil() {
        let config = QwenConfig(
            apiKey: "sk-test",
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!
        )
        // Even passing a timestamp, SDK shouldn't inject if config nil
        let headers = config.buildHeaders(timestamp: 999)
        XCTAssertNil(headers["x-api-timestamp"])
    }

    func testCustomTimestampParserHandlesNoticaSchema() throws {
        let json = #"{"data":{"timestamp":1700000000000},"timestamp":"1700000000000","path":"/api/timestamp"}"#
        let ts = try TimestampConfig.defaultParser(Data(json.utf8))
        XCTAssertEqual(ts, 1700000000000)
    }

    func testCallerCanOverrideInjectedTimestamp() {
        let tsConfig = TimestampConfig(path: "api/timestamp")
        let config = QwenConfig(
            apiKey: "sk-test",
            appName: "UnitTest",
            baseURL: URL(string: "https://example.com/v1")!,
            customHeaders: ["x-api-timestamp": "manual-override"],
            timestampConfig: tsConfig
        )
        let headers = config.buildHeaders(timestamp: 1234567890)
        // customHeaders takes precedence over auto-injected timestamp
        XCTAssertEqual(headers["x-api-timestamp"], "manual-override")
    }

    func testChunkDecoding() throws {
        let json = """
        {"id":"x","choices":[{"index":0,"delta":{"role":"assistant","content":"Hello"},"finish_reason":null}]}
        """
        let chunk = try JSONDecoder().decode(
            ChatCompletionChunk.self,
            from: Data(json.utf8)
        )
        XCTAssertEqual(chunk.choices.first?.delta.content, "Hello")
    }
}
