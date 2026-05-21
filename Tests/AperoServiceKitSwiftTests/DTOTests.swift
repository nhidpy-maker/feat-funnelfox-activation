import XCTest
@testable import AperoServiceKitSwift

final class DTOTests: XCTestCase {

    // MARK: - Question polymorphic payload

    func testDecodeQuestionMCQ() throws {
        let json = #"""
        {
          "id":"quiz.001","type":"MCQ","order":1,"prompt":"pick","quizTime":20,
          "payload":{"options":["a","b","c"],"correctIndex":2}
        }
        """#
        let q = try JSONDecoder().decode(Question.self, from: Data(json.utf8))
        XCTAssertEqual(q.id, "quiz.001")
        XCTAssertEqual(q.type, .mcq)
        XCTAssertEqual(q.prompt, "pick")
        if case .mcq(let options, let correctIndex) = q.payload {
            XCTAssertEqual(options, ["a", "b", "c"])
            XCTAssertEqual(correctIndex, 2)
        } else {
            XCTFail("payload not .mcq")
        }
    }

    func testDecodeQuestionReadAloudWithNullPrompt() throws {
        // API v2: prompt nullable cho READ_ALOUD / SENTENCE_BUILD
        let json = #"""
        {"id":"quiz.002","type":"READ_ALOUD","order":2,"prompt":null,"quizTime":30,
         "payload":{"promptDisplay":"Hello world","options":[]}}
        """#
        let q = try JSONDecoder().decode(Question.self, from: Data(json.utf8))
        XCTAssertNil(q.prompt)
        if case .readAloud(let promptDisplay) = q.payload {
            XCTAssertEqual(promptDisplay, "Hello world")
        } else {
            XCTFail("payload not .readAloud")
        }
    }

    func testDecodeQuestionSentenceBuildCamelCase() throws {
        // API v2: `wordGiven` (camelCase) thay `word_given` (snake_case)
        let json = #"""
        {"id":"quiz.003","type":"SENTENCE_BUILD","order":3,"prompt":null,"quizTime":40,
         "payload":{"wordGiven":["hello","world"],"examples":["Hello world."]}}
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
            id: "quiz.004", type: .mcq, order: 1, prompt: "x", quizTime: 15,
            payload: .mcq(options: ["a", "b"], correctIndex: 0)
        )
        let data = try JSONEncoder().encode(original)
        let back = try JSONDecoder().decode(Question.self, from: data)
        XCTAssertEqual(original, back)
    }

    // MARK: - UserAnswer (camelCase keys ở API v2)

    func testUserAnswerIndexDecode() throws {
        let json = #"{"quizId":"q1","userAnswer":1}"#
        let req = try JSONDecoder().decode(QuizEvalRequest.self, from: Data(json.utf8))
        XCTAssertEqual(req.quizId, "q1")
        XCTAssertEqual(req.userAnswer, .index(1))
    }

    func testUserAnswerTextDecode() throws {
        let json = #"{"quizId":"q1","userAnswer":"Hello"}"#
        let req = try JSONDecoder().decode(QuizEvalRequest.self, from: Data(json.utf8))
        XCTAssertEqual(req.userAnswer, .text("Hello"))
    }

    func testUserAnswerEncode() throws {
        let req = QuizEvalRequest(quizId: "q1", userAnswer: .index(2))
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["quizId"] as? String, "q1")
        XCTAssertEqual(json["userAnswer"] as? Int, 2)
    }

    func testQuizEvalResponseDecode() throws {
        let json = #"""
        {"quizId":"quiz.001","quizType":"MCQ","score":1.0,"feedback":"✅ Correct!",
         "quizCompleted":1,"quizTotal":3,"allQuizCompleted":false}
        """#
        let r = try JSONDecoder().decode(QuizEvalResponse.self, from: Data(json.utf8))
        XCTAssertEqual(r.quizId, "quiz.001")
        XCTAssertEqual(r.quizType, .mcq)
        XCTAssertEqual(r.score, 1.0)
        XCTAssertEqual(r.quizCompleted, 1)
        XCTAssertEqual(r.quizTotal, 3)
        XCTAssertFalse(r.allQuizCompleted)
    }

    // MARK: - Onboarding snake_case body mapping

    func testOnboardingEncodingSnakeCase() throws {
        let req = OnboardingRequest(
            currentCEFR: .A1,
            l1Language: "vi",
            targetLanguage: "en",
            userName: "Minh",
            targetCEFR: .B1,
            topics: ["business"],
            studyDaysPerWeek: 5,
            lessonsPerWeek: 10
        )
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["user_name"] as? String, "Minh")
        XCTAssertEqual(json["current_cefr"] as? String, "A1")
        XCTAssertEqual(json["target_cefr"] as? String, "B1")
        XCTAssertEqual(json["study_days_per_week"] as? Int, 5)
        XCTAssertEqual(json["lessons_per_week"] as? Int, 10)
        XCTAssertEqual(json["l1_language"] as? String, "vi")
        XCTAssertEqual(json["targetLanguage"] as? String, "en")
    }

    func testOnboardingSupportsA0Level() throws {
        let req = OnboardingRequest(currentCEFR: .A0, l1Language: "vi", targetLanguage: "en")
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["current_cefr"] as? String, "A0")
    }

    // MARK: - LessonScore (API v2 shape: sub-dims, V/P/M/LScore, weakestDim)

    func testLessonScoreDecoding() throws {
        let json = #"""
        {
          "lessonId":"lesson.008",
          "scores":{"VScore":20,"PScore":0,"MScore":0,"LScore":5},
          "dims":{
            "D1":{"D1a":0,"D1b":0,"D1c":0,"score":0},
            "D2":{"D2a":100,"D2b":100,"D2c":100,"score":100},
            "D3":{"D3a":100,"D3b":90,"score":95},
            "D4":{"D4a":90,"D4b":100,"score":95},
            "D5":{"D5a":0,"D5b":25,"score":12.5},
            "D6":{"D6a":100,"D6b":100,"score":100}
          },
          "vocabScores":{"resume":0,"role":0},
          "phraseScores":{"Could you help me with this, please?":0},
          "missionScores":{"Introduce yourself briefly and mention your role.":0},
          "weakestDim":"D5",
          "weakestSubDim":"D5a",
          "summary":["Excellent grammatical accuracy.","Did not introduce yourself."],
          "toptip":"Focus on completing all parts of the task."
        }
        """#
        let score = try JSONDecoder().decode(LessonScore.self, from: Data(json.utf8))
        XCTAssertEqual(score.lessonId, "lesson.008")
        XCTAssertEqual(score.scores.vScore, 20)
        XCTAssertEqual(score.scores.lScore, 5)
        XCTAssertEqual(score.dims.d1.score, 0)
        XCTAssertEqual(score.dims.d1.subScores["D1a"], 0)
        XCTAssertEqual(score.dims.d3.subScores["D3b"], 90)
        XCTAssertEqual(score.dims.d5.subScores["D5a"], 0)
        XCTAssertEqual(score.weakestDim, "D5")
        XCTAssertEqual(score.weakestSubDim, "D5a")
        XCTAssertEqual(score.topTip, "Focus on completing all parts of the task.")
        XCTAssertEqual(score.summary.count, 2)
    }

    // MARK: - LessonTurnPayload (camelCase ở API v2)

    func testLessonTurnPayloadDecoding() throws {
        let json = #"""
        {
          "botText":"Hi","situation":"intro",
          "npcLines":[{"emotion":"friendly_warm","action":"gesture_open_palm","pace":"slow","emphasis":["job"]}],
          "correction":null,"hint":"go on","displayMissions":["mission.001"],
          "flags":{"isFinished":false,"missionMoment":true,"justCompleted":["mission.001"]},
          "progress":{"completed":1,"total":3},
          "selectedQuizIds":[],"phase":"lesson"
        }
        """#
        let p = try JSONDecoder().decode(LessonTurnPayload.self, from: Data(json.utf8))
        XCTAssertEqual(p.botText, "Hi")
        XCTAssertEqual(p.flags.missionMoment, true)
        XCTAssertEqual(p.flags.isFinished, false)
        XCTAssertEqual(p.flags.justCompleted, ["mission.001"])
        XCTAssertEqual(p.progress.completed, 1)
        XCTAssertEqual(p.phase, "lesson")
        XCTAssertEqual(p.selectedQuizIds, [])
        XCTAssertEqual(p.displayMissions, ["mission.001"])
        XCTAssertEqual(p.npcLines.count, 1)
        XCTAssertEqual(p.npcLines.first?.emotion, "friendly_warm")
        XCTAssertEqual(p.npcLines.first?.emphasis, ["job"])
    }

    func testLessonTurnPayloadDecodingPhaseOptional() throws {
        // Server thực tế (dev) không trả `phase` — phải decode được không lỗi.
        let json = #"""
        {
          "botText":"Hi","situation":"","npcLines":[],
          "correction":null,"hint":null,"displayMissions":[],
          "flags":{"isFinished":false,"missionMoment":false,"justCompleted":[]},
          "progress":{"completed":0,"total":3},
          "selectedQuizIds":[]
        }
        """#
        let p = try JSONDecoder().decode(LessonTurnPayload.self, from: Data(json.utf8))
        XCTAssertNil(p.phase)
        XCTAssertEqual(p.displayMissions, [])
        XCTAssertEqual(p.flags.justCompleted, [])
    }

    // MARK: - Lesson list item (status UPCOMING + missions.introAudioUrl)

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

    func testLessonDecodingUpcomingWithMissionAudio() throws {
        let json = #"""
        {
          "id":"l2","lessonRef":"lesson.075",
          "missions":[
            {"id":"mission.075","title":"Describe your experience.","intro":"Share your experience.","introAudioUrl":"https://cdn.example/audio.mp3","order":1}
          ],
          "status":"UPCOMING","unlockedAt":null,"completedAt":null,"lastScore":null,
          "scenario":{"id":"s2","title":"S","description":null,"backgroundImg":null},
          "context":{"id":"c2","name":"Work"},
          "topic":{"id":"t2","name":"Remote"}
        }
        """#
        let lesson = try JSONDecoder().decode(Lesson.self, from: Data(json.utf8))
        XCTAssertEqual(lesson.status, .upcoming)
        XCTAssertEqual(lesson.missions.first?.introAudioUrl, "https://cdn.example/audio.mp3")
        XCTAssertEqual(lesson.missions.first?.order, 1)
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

    // MARK: - Dashboard (API v2 endpoint mới)

    func testDashboardDecoding() throws {
        let json = #"""
        {
          "status":"Active",
          "qualityScore":[
            {"date":"2026-05-13","avgScore":null},
            {"date":"2026-05-14","avgScore":78}
          ],
          "learningTime":{
            "period":"week",
            "entries":[
              {"label":"Mon","date":"2026-05-13","durationMinutes":0},
              {"label":"Tue","date":"2026-05-14","durationMinutes":22}
            ],
            "totalMinutes":22,
            "avgMinutes":22
          },
          "overallScore":{
            "LScore":76,
            "dims":{"D1":68,"D2":79,"D3":81,"D4":76,"D5":83,"D6":78},
            "weakestDim":"D1","strongestDim":"D5",
            "trend":{"D1":"+0.00","D2":"+1.50"},
            "lastOverallFeedback":"Good progress.",
            "lastUpdatedAt":"2026-05-19T10:00:00.000Z",
            "batchCount":3,"totalLessons":9
          }
        }
        """#
        let d = try JSONDecoder().decode(Dashboard.self, from: Data(json.utf8))
        XCTAssertEqual(d.status, .active)
        XCTAssertEqual(d.qualityScore.count, 2)
        XCTAssertNil(d.qualityScore[0].avgScore)
        XCTAssertEqual(d.qualityScore[1].avgScore, 78)
        XCTAssertEqual(d.learningTime.period, .week)
        XCTAssertEqual(d.learningTime.totalMinutes, 22)
        XCTAssertEqual(d.overallScore?.lScore, 76)
        XCTAssertEqual(d.overallScore?.weakestDim, "D1")
        XCTAssertEqual(d.overallScore?.dims["D1"], 68)
    }

    func testDashboardOffPaceStatus() throws {
        // "Off pace" có space — raw value match.
        let json = #"""
        {"status":"Off pace","qualityScore":[],
         "learningTime":{"period":"week","entries":[],"totalMinutes":0,"avgMinutes":null},
         "overallScore":null}
        """#
        let d = try JSONDecoder().decode(Dashboard.self, from: Data(json.utf8))
        XCTAssertEqual(d.status, .offPace)
        XCTAssertNil(d.overallScore)
    }

    // MARK: - PaginatedLessons

    func testPaginatedLessonsDecode() throws {
        let json = #"""
        {
          "data":[
            {"id":"l1","lessonRef":"lesson.001","missions":[],"status":"AVAILABLE",
             "unlockedAt":null,"completedAt":null,"lastScore":null,
             "scenario":{"id":"s1","title":"S","description":null,"backgroundImg":null},
             "context":{"id":"c1","name":"C"},"topic":{"id":"t1","name":"T"}}
          ],
          "total":4,"page":1,"limit":10
        }
        """#
        let p = try JSONDecoder().decode(PaginatedLessons.self, from: Data(json.utf8))
        XCTAssertEqual(p.total, 4)
        XCTAssertEqual(p.page, 1)
        XCTAssertEqual(p.limit, 10)
        XCTAssertEqual(p.data.count, 1)
    }
}
