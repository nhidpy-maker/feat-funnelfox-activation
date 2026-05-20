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

    func testLessonTurn() throws {
        let json = #"""
        {"type":"lesson_turn","stepIndex":5,"data":{
          "bot_text":"Hi","situation":"intro","npc_lines":[],
          "correction":null,"hint":null,"display_missions":true,
          "flags":{"is_finished":false,"mission_moment":false,"just_completed":false},
          "progress":{"completed":1,"total":3},
          "selected_quiz_ids":[],"phase":"lesson"
        }}
        """#
        let e = try decodeOne(json)
        if case .lessonTurn(let p) = e {
            XCTAssertEqual(p.botText, "Hi")
            XCTAssertEqual(p.progress.total, 3)
        } else {
            XCTFail("expected .lessonTurn, got \(String(describing: e))")
        }
    }

    func testTtsReady() throws {
        let json = #"""
        {"type":"tts_ready","stepIndex":6,"data":{"audioUrl":"ai-core-tts/20260518/abc.mp3"}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .ttsReady(audioUrl: "ai-core-tts/20260518/abc.mp3"))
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

    func testStreamEnd() throws {
        let json = #"""
        {"type":"stream_end","stepIndex":7,"data":{
          "text":"Bye","audioUrl":"ai-core-tts/20260518/xyz.mp3",
          "is_finished":true,"selected_quiz_ids":["quiz.001","quiz.002"]
        }}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .streamEnd(
            text: "Bye",
            audioUrl: "ai-core-tts/20260518/xyz.mp3",
            isFinished: true,
            selectedQuizIds: ["quiz.001", "quiz.002"]
        ))
    }

    func testStreamEndOptionalFieldsAbsent() throws {
        let json = #"""
        {"type":"stream_end","data":{"is_finished":false,"selected_quiz_ids":[]}}
        """#
        let e = try decodeOne(json)
        XCTAssertEqual(e, .streamEnd(text: nil, audioUrl: nil, isFinished: false, selectedQuizIds: []))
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
