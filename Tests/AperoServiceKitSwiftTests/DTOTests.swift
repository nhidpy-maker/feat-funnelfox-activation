import XCTest
@testable import AperoServiceKitSwift

final class DTOTests: XCTestCase {

    // MARK: - Question polymorphic payload

    func testDecodeQuestionMCQ() throws {
        let json = #"""
        {
          "id":"q1","type":"MCQ","order":1,"prompt":"pick","quizTime":20,
          "payload":{"options":["a","b","c"],"correctIndex":2}
        }
        """#
        let q = try JSONDecoder().decode(Question.self, from: Data(json.utf8))
        XCTAssertEqual(q.id, "q1")
        XCTAssertEqual(q.type, .mcq)
        if case .mcq(let options, let correctIndex) = q.payload {
            XCTAssertEqual(options, ["a", "b", "c"])
            XCTAssertEqual(correctIndex, 2)
        } else {
            XCTFail("payload not .mcq")
        }
    }

    func testDecodeQuestionReadAloud() throws {
        let json = #"""
        {"id":"q2","type":"READ_ALOUD","order":2,"prompt":"read","quizTime":30,
         "payload":{"promptDisplay":"Hello world","options":[]}}
        """#
        let q = try JSONDecoder().decode(Question.self, from: Data(json.utf8))
        if case .readAloud(let promptDisplay) = q.payload {
            XCTAssertEqual(promptDisplay, "Hello world")
        } else {
            XCTFail("payload not .readAloud")
        }
    }

    func testDecodeQuestionSentenceBuild() throws {
        let json = #"""
        {"id":"q3","type":"SENTENCE_BUILD","order":3,"prompt":"build","quizTime":40,
         "payload":{"word_given":["hello","world"],"examples":["Hello world."]}}
        """#
        let q = try JSONDecoder().decode(Question.self, from: Data(json.utf8))
        if case .sentenceBuild(let wordGiven, let examples) = q.payload {
            XCTAssertEqual(wordGiven, ["hello", "world"])
            XCTAssertEqual(examples, ["Hello world."])
        } else {
            XCTFail("payload not .sentenceBuild")
        }
    }

    func testQuestionRoundTrip() throws {
        let original = Question(
            id: "q4", type: .mcq, order: 1, prompt: "x", quizTime: 15,
            payload: .mcq(options: ["a", "b"], correctIndex: 0)
        )
        let data = try JSONEncoder().encode(original)
        let back = try JSONDecoder().decode(Question.self, from: data)
        XCTAssertEqual(original, back)
    }

    // MARK: - UserAnswer

    func testUserAnswerIndexDecode() throws {
        let json = #"{"quiz_id":"q1","user_answer":1}"#
        let req = try JSONDecoder().decode(QuizEvalRequest.self, from: Data(json.utf8))
        XCTAssertEqual(req.quizId, "q1")
        XCTAssertEqual(req.userAnswer, .index(1))
    }

    func testUserAnswerTextDecode() throws {
        let json = #"{"quiz_id":"q1","user_answer":"Hello"}"#
        let req = try JSONDecoder().decode(QuizEvalRequest.self, from: Data(json.utf8))
        XCTAssertEqual(req.userAnswer, .text("Hello"))
    }

    func testUserAnswerEncode() throws {
        let req = QuizEvalRequest(quizId: "q1", userAnswer: .index(2))
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["quiz_id"] as? String, "q1")
        XCTAssertEqual(json["user_answer"] as? Int, 2)
    }

    // MARK: - Onboarding snake_case mapping

    func testOnboardingEncodingSnakeCase() throws {
        let req = OnboardingRequest(
            currentCEFR: .A1,
            userName: "Minh",
            targetCEFR: .B1,
            topics: ["business"],
            studyDaysPerWeek: 5,
            lessonsPerWeek: 10,
            l1Language: "vi"
        )
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["user_name"] as? String, "Minh")
        XCTAssertEqual(json["current_cefr"] as? String, "A1")
        XCTAssertEqual(json["target_cefr"] as? String, "B1")
        XCTAssertEqual(json["study_days_per_week"] as? Int, 5)
        XCTAssertEqual(json["lessons_per_week"] as? Int, 10)
        XCTAssertEqual(json["l1_language"] as? String, "vi")
    }

    // MARK: - LessonScore snake_case

    func testLessonScoreDecoding() throws {
        let json = #"""
        {
          "scores":{"L_score":82},
          "dims":{
            "D1":{"score":0.85,"label":"Pronunciation"},
            "D2":{"score":0.78,"label":"Fluency"},
            "D3":{"score":0.9,"label":"Grammar"},
            "D4":{"score":0.8,"label":"Vocabulary"},
            "D5":{"score":0.75,"label":"Task Completion"},
            "D6":{"score":0.88,"label":"Register"}
          },
          "vocab_scores":{"v.1":1.0},
          "phrase_scores":{"p.1":0.5},
          "mission_scores":{"m.1":1.0},
          "weakest_sub_dim":"D2.pace",
          "summary":["a","b"],
          "toptip":"keep going"
        }
        """#
        let score = try JSONDecoder().decode(LessonScore.self, from: Data(json.utf8))
        XCTAssertEqual(score.scores.lScore, 82)
        XCTAssertEqual(score.dims.d1.label, "Pronunciation")
        XCTAssertEqual(score.dims.d2.score, 0.78)
        XCTAssertEqual(score.vocabScores["v.1"], 1.0)
        XCTAssertEqual(score.weakestSubDim, "D2.pace")
        XCTAssertEqual(score.topTip, "keep going")
    }

    // MARK: - LessonTurnPayload mapping

    func testLessonTurnPayloadDecoding() throws {
        let json = #"""
        {
          "bot_text":"Hi","situation":"intro","npc_lines":["Hello"],
          "correction":null,"hint":"go on","display_missions":true,
          "flags":{"is_finished":false,"mission_moment":true,"just_completed":false},
          "progress":{"completed":1,"total":3},
          "selected_quiz_ids":[],"phase":"lesson"
        }
        """#
        let p = try JSONDecoder().decode(LessonTurnPayload.self, from: Data(json.utf8))
        XCTAssertEqual(p.botText, "Hi")
        XCTAssertEqual(p.flags.missionMoment, true)
        XCTAssertEqual(p.progress.completed, 1)
        XCTAssertEqual(p.phase, "lesson")
    }

    // MARK: - Lesson list item

    func testLessonDecodingLockedNullScore() throws {
        let json = #"""
        {
          "id":"l1","lessonRef":"lesson.001","missions":[],
          "status":"LOCKED","unlockedAt":null,"completedAt":null,"lastScore":null,
          "scenario":{"id":"s1","title":"T","description":null},
          "context":{"id":"c1","name":"Ctx"},
          "topic":{"id":"t1","name":"Tpc"}
        }
        """#
        let lesson = try JSONDecoder().decode(Lesson.self, from: Data(json.utf8))
        XCTAssertEqual(lesson.status, .locked)
        XCTAssertNil(lesson.lastScore)
    }

    // MARK: - PresignedURLResponse

    func testPresignedURLDecoding() throws {
        let json = #"""
        {"url":"https://s3.amazonaws.com/bucket/file?X-Amz-Signature=abc","key":"uploads/audio.mp3","expiresIn":3600}
        """#
        let resp = try JSONDecoder().decode(PresignedURLResponse.self, from: Data(json.utf8))
        XCTAssertEqual(resp.key, "uploads/audio.mp3")
        XCTAssertEqual(resp.expiresIn, 3600)
        XCTAssertEqual(resp.url.host, "s3.amazonaws.com")
    }
}
