import XCTest
@testable import AperoServiceKitSwift

final class NetworkLoggerTests: XCTestCase {

    // MARK: - Redaction

    func testRedactedHeadersMasksSensitiveValues() {
        let headers = [
            "Authorization": "Bearer secrettokenvalue123456",
            "x-api-key": "abcdef123456",
            "x-api-signature": "longsignaturevalue==",
            "Content-Type": "application/json",
            "App-name": "MyApp"
        ]

        let redacted = NetworkLogger.redactedHeaders(headers)

        // Header thường giữ nguyên
        XCTAssertEqual(redacted["Content-Type"], "application/json")
        XCTAssertEqual(redacted["App-name"], "MyApp")

        // Header nhạy cảm bị mask, không còn chứa giá trị gốc
        XCTAssertNotEqual(redacted["Authorization"], headers["Authorization"])
        XCTAssertNotEqual(redacted["x-api-key"], headers["x-api-key"])
        XCTAssertNotEqual(redacted["x-api-signature"], headers["x-api-signature"])
        XCTAssertFalse(redacted["Authorization"]!.contains("secrettokenvalue"))
        XCTAssertTrue(redacted["Authorization"]!.contains("…"))
    }

    func testRedactionIsCaseInsensitive() {
        let headers = ["AUTHORIZATION": "Bearer supersecretvalue"]
        let redacted = NetworkLogger.redactedHeaders(headers)
        XCTAssertNotEqual(redacted["AUTHORIZATION"], headers["AUTHORIZATION"])
        XCTAssertFalse(redacted["AUTHORIZATION"]!.contains("supersecret"))
    }

    func testRedactedHeadersWithNilReturnsEmpty() {
        XCTAssertTrue(NetworkLogger.redactedHeaders(nil).isEmpty)
    }

    func testMaskShortValueHidesEntirely() {
        // Giá trị ngắn (<= 8 ký tự) bị che hoàn toàn, chỉ lộ độ dài
        let masked = NetworkLogger.mask("short")
        XCTAssertFalse(masked.contains("short"))
        XCTAssertTrue(masked.contains("len=5"))
    }

    // MARK: - Default enabled + no-op khi tắt

    func testDisabledLoggerIsNoOp() {
        // Khi tắt, gọi mọi method không được crash.
        let logger = NetworkLogger(isEnabled: false)
        XCTAssertFalse(logger.isEnabled)
        var req = URLRequest(url: URL(string: "https://example.com")!)
        req.httpMethod = "GET"
        logger.logRequest(id: 1, request: req)
        logger.logError(id: 1, error: ApeError.cancelled)
        logger.logTimestampRefresh()
        logger.logTokenRefresh()
    }

    func testNextIDIsMonotonic() {
        let a = NetworkLogger.nextID()
        let b = NetworkLogger.nextID()
        XCTAssertGreaterThan(b, a)
    }
}
