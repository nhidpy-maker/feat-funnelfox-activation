import XCTest
@testable import AperoServiceKitSwift

final class PresignedUploadTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    func testPutAbsoluteRoutesToFullURL() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/uploads/audio.mp3?X-Amz-Signature=abc123")!
        var capturedURL: URL?
        var capturedMethod: String?
        var capturedContentType: String?
        var capturedAuth: String?
        var capturedAppName: String?

        MockURLProtocol.responder = { req in
            capturedURL = req.url
            capturedMethod = req.httpMethod
            capturedContentType = req.value(forHTTPHeaderField: "Content-Type")
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            capturedAppName = req.value(forHTTPHeaderField: "App-name")
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data())
        }

        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            bundleId: "vn.apero.test",
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: TokenStore(accessToken: "xyz", refreshToken: "r")
        )
        let http = HTTPClient(config: config)
        _ = try await http.putAbsolute(
            url: presignedURL,
            body: Data("audio binary".utf8),
            contentType: "audio/mpeg"
        )

        // URL phải là presigned (không append baseURL)
        XCTAssertEqual(capturedURL?.host, "s3.amazonaws.com")
        XCTAssertEqual(capturedURL?.query?.contains("X-Amz-Signature=abc123"), true)
        XCTAssertEqual(capturedMethod, "PUT")
        XCTAssertEqual(capturedContentType, "audio/mpeg")
        // SDK KHÔNG inject Authorization/App-name vào presigned PUT (presigned URL đã ký sẵn)
        XCTAssertNil(capturedAuth)
        XCTAssertNil(capturedAppName)
    }

    func testUploadAudioTwoStep() async throws {
        var stepCounter = 0
        var presignedRequestURL: URL?
        var s3RequestURL: URL?

        MockURLProtocol.responder = { req in
            stepCounter += 1
            if stepCounter == 1 {
                // Step 1: GET presigned URL
                presignedRequestURL = req.url
                let body = #"""
                {"statusCode":201,"data":{"url":"https://cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com/iip505/20260525/abc/x.mp3?sig=1","path":"iip505/20260525/abc/x.mp3"}}
                """#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            } else {
                // Step 2: PUT S3
                s3RequestURL = req.url
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, Data())
            }
        }

        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig()
        )
        let http = HTTPClient(config: config)
        let upload = UploadService(http: http)
        let path = try await upload.uploadAudio(
            data: Data("audio".utf8),
            fileName: "x.mp3",
            contentType: "audio/mpeg"
        )
        XCTAssertEqual(path, "iip505/20260525/abc/x.mp3")
        XCTAssertEqual(stepCounter, 2)
        XCTAssertEqual(presignedRequestURL?.host, "api.example.com")
        XCTAssertEqual(s3RequestURL?.host, "cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com")
    }
}
