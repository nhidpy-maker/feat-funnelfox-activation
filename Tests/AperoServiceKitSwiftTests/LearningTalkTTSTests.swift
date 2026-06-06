import XCTest
@testable import AperoServiceKitSwift

final class LearningTalkTTSTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    private func makeHTTP(tokenStore: TokenStore = TokenStore(accessToken: "a1", refreshToken: "r1")) -> HTTPClient {
        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
        )
        return HTTPClient(config: config)
    }

    private func readBody(_ req: URLRequest) -> Data? {
        req.httpBody ?? req.httpBodyStream.flatMap { stream -> Data? in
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
    }

    // MARK: - talk/start

    func testTalkStartResumeReturnsRunning() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/talk/start")
            XCTAssertEqual(req.httpMethod, "POST")
            let body = #"""
            {"statusCode":201,"message":"Success","data":{
              "status":"running","timeTalkSec":300,"elapsedSec":200,"remainingSec":100}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        let state = try await service.talkStart(conversationId: "conv-1")

        XCTAssertEqual(state.status, .running)
        XCTAssertEqual(state.timeTalkSec, 300)
        XCTAssertEqual(state.elapsedSec, 200)
        XCTAssertEqual(state.remainingSec, 100)
    }

    func testTalkStartNotStartedIsNoOp() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":201,"message":"Success","data":{
              "status":"notStarted","timeTalkSec":300,"elapsedSec":0,"remainingSec":300}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        let state = try await service.talkStart(conversationId: "conv-1")

        XCTAssertEqual(state.status, .notStarted)
        XCTAssertEqual(state.remainingSec, 300)
    }

    // MARK: - talk/end

    func testTalkEndPauseReturnsPending() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/talk/end")
            XCTAssertEqual(req.httpMethod, "POST")
            let body = #"""
            {"statusCode":201,"message":"Success","data":{
              "status":"pending","timeTalkSec":300,"elapsedSec":200,"remainingSec":100}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        let state = try await service.talkEnd(conversationId: "conv-1")

        XCTAssertEqual(state.status, .pending)
        XCTAssertEqual(state.elapsedSec, 200)
    }

    func testTalkEndConversationFinishedThrowsERR100() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":400,"message":"Conversation already finished",
             "errorCode":"ERR100","timestamp":"2026-06-06T10:00:00.000Z",
             "path":"/api/v1/learning/session/conv-1/talk/end"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        do {
            _ = try await service.talkEnd(conversationId: "conv-1")
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 400)
            XCTAssertEqual(errorCode, "ERR100")
        }
    }

    // MARK: - Decode-lenient

    func testTalkTimerUnknownStatusDoesNotCrash() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":201,"message":"Success","data":{
              "status":"someNewServerStatus","timeTalkSec":300,"elapsedSec":50,"remainingSec":250}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        let state = try await service.talkStart(conversationId: "conv-1")

        XCTAssertEqual(state.status, .unknown)
        XCTAssertEqual(state.remainingSec, 250)
    }

    // MARK: - tts

    func testTextToSpeechReturnsAudioUrl() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { [self] req in
            XCTAssertEqual(req.url?.path, "/v1/tts")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = readBody(req)
            let body = #"""
            {"statusCode":201,"message":"Success","data":{
              "audioUrl":"https://static.apero.vn/ai-core-tts/20260606/output/abc123_0.mp3"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        let result = try await service.textToSpeech(text: "Hello! Can you introduce yourself?")

        XCTAssertEqual(result.audioUrl, "https://static.apero.vn/ai-core-tts/20260606/output/abc123_0.mp3")

        let json = try XCTUnwrap(
            (capturedBody.flatMap { try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        )
        XCTAssertEqual(json["text"] as? String, "Hello! Can you introduce yourself?")
    }

    func testTextToSpeechEmptyTextThrowsERR16() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":400,"message":"text should not be empty",
             "errorCode":"ERR16","timestamp":"2026-06-06T10:00:00.000Z","path":"/api/v1/tts"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = LearningService(http: makeHTTP())
        do {
            _ = try await service.textToSpeech(text: "")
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
}
