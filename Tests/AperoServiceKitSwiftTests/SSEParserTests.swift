import XCTest
@testable import AperoServiceKitSwift

final class SSEParserTests: XCTestCase {

    let decoder = JSONDecoder()

    func decodeOne(_ json: String) throws -> LearningStreamEvent? {
        try LearningSSEParser.parse(jsonData: Data(json.utf8), decoder: decoder)
    }

    func testStreamChunk() throws {
        let json = #"""
        {"type":"stream_chunk","stepIndex":1,"data":{"chunkType":"text","content":"Hello "}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .streamChunk(content: "Hello "))
    }

    func testLessonTurnCamelCase() throws {
        // API v2: payload camelCase (botText, npcLines[NpcLine], displayMissions[String], selectedQuizIds, flags.*).
        // `phase` server có thể omit → optional.
        let json = #"""
        {"type":"lesson_turn","stepIndex":5,"data":{
          "botText":"Hi","situation":"intro","npcLines":[],
          "correction":null,"hint":null,"displayMissions":[],
          "flags":{"isFinished":false,"missionMoment":false,"justCompleted":[]},
          "progress":{"completed":1,"total":3},
          "selectedQuizIds":[]
        }}
        """#
        let e = try decodeOne(json)
        if case .lessonTurn(let p) = e {
            XCTAssertEqual(p.botText, "Hi")
            XCTAssertEqual(p.progress?.total, 3)
            XCTAssertEqual(p.flags.isFinished, false)
            XCTAssertEqual(p.displayMissions, [])
            XCTAssertNil(p.phase)
        } else {
            XCTFail("expected .lessonTurn, got \(String(describing: e))")
        }
    }

    func testLessonTurnTerminalVariantOmitsBotText() throws {
        // Server gửi cùng `type:"lesson_turn"` ở session-end (timeout/finished) nhưng lược
        // bỏ `botText`/`npcLines`/`hint`/`progress`/`displayMissions`/`phase`, chỉ giữ
        // `flags.isFinished`, `selectedQuizIds`, `reason`. Phải decode được mà không throw.
        let json = #"""
        {"type":"lesson_turn","stepIndex":0,"data":{
          "flags":{"isFinished":true},
          "selectedQuizIds":["quiz.236","quiz.8304"],
          "reason":"timeout"
        }}
        """#
        let e = try decodeOne(json)
        guard case .lessonTurn(let p) = e else {
            XCTFail("expected .lessonTurn, got \(String(describing: e))")
            return
        }
        XCTAssertNil(p.botText)
        XCTAssertNil(p.progress)
        XCTAssertNil(p.phase)
        XCTAssertEqual(p.npcLines, [])
        XCTAssertEqual(p.displayMissions, [])
        XCTAssertTrue(p.flags.isFinished)
        XCTAssertFalse(p.flags.missionMoment)
        XCTAssertEqual(p.flags.justCompleted, [])
        XCTAssertEqual(p.selectedQuizIds, ["quiz.236", "quiz.8304"])
        XCTAssertEqual(p.reason, "timeout")
    }

    func testTtsReadyFullHttpsUrl() throws {
        // API v2: audioUrl giờ là full HTTPS URL (không cần prepend CDN base).
        let json = #"""
        {"type":"tts_ready","stepIndex":6,"data":{"audioUrl":"https://static.apero.vn/ai-core-tts/20260518/abc.mp3"}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .ttsReady(audioUrl: "https://static.apero.vn/ai-core-tts/20260518/abc.mp3"))
    }

    func testTtsError() throws {
        let json = #"""
        {"type":"tts_error","stepIndex":6,"data":{"code":"TTS_FAILED","reason":"No audio","retryable":true}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .ttsError(code: "TTS_FAILED", reason: "No audio", retryable: true))
    }

    func testTtsTimeout() throws {
        let json = #"""
        {"type":"tts_timeout","stepIndex":6,"data":{"code":"TIMEOUT","reason":"timed out","retryable":true}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .ttsTimeout(code: "TIMEOUT", reason: "timed out", retryable: true))
    }

    func testStreamEndCamelCase() throws {
        // API v2: isFinished + selectedQuizIds camelCase; audioUrl full URL.
        let json = #"""
        {"type":"stream_end","stepIndex":7,"data":{
          "text":"Bye","audioUrl":"https://static.apero.vn/ai-core-tts/20260518/xyz.mp3",
          "isFinished":true,"selectedQuizIds":["quiz.001","quiz.002"]
        }}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .streamEnd(
            text: "Bye",
            audioUrl: "https://static.apero.vn/ai-core-tts/20260518/xyz.mp3",
            isFinished: true,
            selectedQuizIds: ["quiz.001", "quiz.002"],
            reason: nil
        ))
    }

    func testStreamEndOptionalFieldsAbsent() throws {
        let json = #"""
        {"type":"stream_end","data":{"isFinished":false,"selectedQuizIds":[]}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .streamEnd(text: nil, audioUrl: nil, isFinished: false, selectedQuizIds: [], reason: nil))
    }

    func testStreamEndTimeoutReason() throws {
        // API v2: stream_end có thể kèm `reason: "timeout"` khi timeTalk hết hạn.
        let json = #"""
        {"type":"stream_end","data":{
          "isFinished":true,"selectedQuizIds":["quiz.001"],"reason":"timeout"
        }}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .streamEnd(
            text: nil,
            audioUrl: nil,
            isFinished: true,
            selectedQuizIds: ["quiz.001"],
            reason: "timeout"
        ))
    }

    func testFatalError() throws {
        let json = #"{"type":"error","data":{"message":"Conversation not found"}}"#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .error(message: "Conversation not found"))
    }

    func testUnknownEventTypeIsSkipped() throws {
        let json = #"{"type":"future_event","data":{"x":1}}"#
        let e = try decodeOne(json)
        XCTAssertNil(e)
    }
}
