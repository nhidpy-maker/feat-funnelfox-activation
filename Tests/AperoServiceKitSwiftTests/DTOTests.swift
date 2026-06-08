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
            l1Language: .vi,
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
        let req = OnboardingRequest(currentCEFR: .A0, l1Language: .vi, targetLanguage: "en")
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["current_cefr"] as? String, "A0")
    }

    // MARK: - LessonScore (API v2 — section 5.8 nested shape)

    func testLessonScoreDecoding() throws {
        let json = #"""
        {
          "lessonScore": {
            "lessonId": "lesson.001",
            "scores": { "VScore": 70, "PScore": 33.33, "MScore": 66.67, "LScore": 59.17 },
            "count": {
              "vocabCompleted": 4, "vocabTotal": 5,
              "phraseCompleted": 1, "phraseTotal": 3,
              "missionCompleted": 2, "missionTotal": 3,
              "topMistakesTotal": 3
            },
            "dims": {
              "D1": { "D1a": 0, "D1b": 0, "D1c": 0, "score": 0 },
              "D2": { "D2a": 0, "D2b": 0, "D2c": 0, "score": 0 },
              "D3": { "D3a": 80, "D3b": 80, "score": 80 },
              "D4": { "D4a": 80, "D4b": 80, "score": 80 },
              "D5": { "D5a": 33, "D5b": 50, "score": 42 },
              "D6": { "D6a": 90, "D6b": 90, "score": 90 }
            },
            "vocabScores": { "hello": 1, "name": 1, "job": 0.5, "good": 0 },
            "phraseScores": { "Hello, nice to meet you": 1, "Thank you": 0 },
            "missionScores": { "Introduce yourself": 1, "Ask a question": 0 },
            "weakestDim": "D1",
            "weakestSubDim": "D1a",
            "summary": ["Excellent grammar.", "Missed using target vocab."],
            "toptip": "Focus on completing all parts of the task.",
            "topMistakes": [
              { "wrong": "I am work in accounting", "correct": "I work in accounting" },
              { "wrong": "She go to school", "correct": "She went to school" }
            ]
          },
          "lesson": {
            "scenarioTitle": "HR Phone Screen",
            "contextName": "Work", "topicName": "Job Hunting", "level": "A2"
          },
          "nextLesson": {
            "lessonId": "uuid-next",
            "scenarioTitle": "HR Phone Screen",
            "contextName": "Work", "topicName": "Job Hunting", "level": "B1"
          }
        }
        """#
        let score = try JSONDecoder().decode(LessonScore.self, from: Data(json.utf8))
        XCTAssertEqual(score.lessonScore.lessonId, "lesson.001")
        XCTAssertEqual(score.lessonScore.scores.lScore, 59.17, accuracy: 0.001)
        XCTAssertEqual(score.lessonScore.scores.vScore, 70, accuracy: 0.001)
        XCTAssertEqual(score.lessonScore.count.vocabCompleted, 4)
        XCTAssertEqual(score.lessonScore.count.vocabTotal, 5)
        XCTAssertEqual(score.lessonScore.count.missionCompleted, 2)
        XCTAssertEqual(score.lessonScore.count.missionTotal, 3)
        XCTAssertEqual(score.lessonScore.count.topMistakesTotal, 3)
        XCTAssertEqual(score.lessonScore.dims.d3.score, 80, accuracy: 0.001)
        XCTAssertEqual(score.lessonScore.dims.d3.subScores["D3a"], 80)
        XCTAssertEqual(score.lessonScore.dims.d1.score, 0, accuracy: 0.001)
        XCTAssertEqual(score.lessonScore.dims.d1.subScores["D1c"], 0)
        XCTAssertEqual(score.lessonScore.vocabScores["job"], 0.5)
        XCTAssertEqual(score.lessonScore.weakestDim, "D1")
        XCTAssertEqual(score.lessonScore.weakestSubDim, "D1a")
        XCTAssertEqual(score.lessonScore.summary.count, 2)
        XCTAssertEqual(score.lessonScore.toptip, "Focus on completing all parts of the task.")
        XCTAssertEqual(score.lessonScore.topMistakes.count, 2)
        XCTAssertEqual(score.lessonScore.topMistakes.first?.wrong, "I am work in accounting")
        XCTAssertEqual(score.lesson?.level, "A2")
        XCTAssertEqual(score.nextLesson?.lessonId, "uuid-next")
        XCTAssertEqual(score.nextLesson?.level, "B1")
    }

    func testLessonScoreDecodingNextLessonNull() throws {
        // `nextLesson` = null khi đã hoàn thành toàn bộ LP (hoặc Explore C2).
        let json = #"""
        {
          "lessonScore": {
            "lessonId": "lesson.001",
            "scores": { "VScore": 0, "PScore": 0, "MScore": 0, "LScore": 0 },
            "count": {
              "vocabCompleted": 0, "vocabTotal": 0,
              "phraseCompleted": 0, "phraseTotal": 0,
              "missionCompleted": 0, "missionTotal": 0,
              "topMistakesTotal": 0
            },
            "dims": {
              "D1": { "score": 0 }, "D2": { "score": 0 },
              "D3": { "score": 0 }, "D4": { "score": 0 },
              "D5": { "score": 0 }, "D6": { "score": 0 }
            },
            "vocabScores": {}, "phraseScores": {}, "missionScores": {},
            "weakestDim": null, "weakestSubDim": null,
            "summary": [], "toptip": null, "topMistakes": []
          },
          "lesson": null,
          "nextLesson": null
        }
        """#
        let score = try JSONDecoder().decode(LessonScore.self, from: Data(json.utf8))
        XCTAssertNil(score.nextLesson)
        XCTAssertNil(score.lesson)
        XCTAssertNil(score.lessonScore.weakestDim)
        XCTAssertNil(score.lessonScore.toptip)
        XCTAssertTrue(score.lessonScore.topMistakes.isEmpty)
        XCTAssertTrue(score.lessonScore.summary.isEmpty)
    }

    // MARK: - LessonTurnPayload (camelCase ở API v2)

    func testLessonTurnPayloadDecoding() throws {
        let json = #"""
        {
          "botText":"Hi","situation":"intro",
          "npcLines":[{"emotion":"friendly_warm","action":"gesture_open_palm","pace":"slow","emphasis":["job"]}],
          "correction":null,"hint":"go on","displayMissions":["mission.001"],
          "flags":{"isFinished":false,"missionMoment":true,"missionMomentTitle":"Tell the interviewer what your last job was","justCompleted":["mission.001"]},
          "progress":{"completed":1,"total":3},
          "selectedQuizIds":[],"phase":"lesson"
        }
        """#
        let p = try JSONDecoder().decode(LessonTurnPayload.self, from: Data(json.utf8))
        XCTAssertEqual(p.botText, "Hi")
        XCTAssertEqual(p.flags.missionMoment, true)
        XCTAssertEqual(p.flags.missionMomentTitle, "Tell the interviewer what your last job was")
        XCTAssertEqual(p.flags.isFinished, false)
        XCTAssertEqual(p.flags.justCompleted, ["mission.001"])
        XCTAssertEqual(p.progress?.completed, 1)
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
        XCTAssertNil(p.flags.missionMomentTitle)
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
        XCTAssertNil(lesson.checkpoint)
    }

    func testLessonDecodingWithCheckpoint() throws {
        let json = #"""
        {
          "id":"l3","lessonRef":"lesson.002","missions":[],
          "status":"COMPLETED","unlockedAt":null,"completedAt":"2026-05-20T08:34:09.320Z","lastScore":null,
          "scenario":{"id":"s3","title":"T","description":null},
          "context":{"id":"c3","name":"Ctx"},
          "topic":{"id":"t3","name":"Tpc"},
          "checkpoint":{"type":"pathProgress","message":"Quarter of the Way There"}
        }
        """#
        let lesson = try JSONDecoder().decode(Lesson.self, from: Data(json.utf8))
        XCTAssertEqual(lesson.status, .completed)
        XCTAssertEqual(lesson.checkpoint?.type, "pathProgress")
        XCTAssertEqual(lesson.checkpoint?.message, "Quarter of the Way There")
    }

    // MARK: - LessonDetail pendingScore (§5.3)

    /// Helper: lesson detail JSON với pendingScore tuỳ biến.
    private func lessonDetailJSON(pendingScore: String, pendingConvId: String) -> String {
        #"""
        {
          "id":"l1","lessonRef":"lesson.001",
          "intro":"Hi","introAudioUrl":null,
          "pendingScore":\#(pendingScore),"pendingScoreConversationId":\#(pendingConvId),
          "timeTalk":300,"timeQuiz":150,
          "scenario":{"id":"s1","title":"T","description":null,"backgroundImg":null},
          "level":{"code":"A1","label":"A1"},
          "missions":[],"vocabulary":[],"phrases":[],"questions":[]
        }
        """#
    }

    func testLessonDetailPendingScoreFalse() throws {
        let json = lessonDetailJSON(pendingScore: "false", pendingConvId: "null")
        let detail = try JSONDecoder().decode(LessonDetail.self, from: Data(json.utf8))
        XCTAssertFalse(detail.pendingScore)
        XCTAssertNil(detail.pendingScoreConversationId)
    }

    func testLessonDetailPendingScoreTrue() throws {
        let json = lessonDetailJSON(pendingScore: "true", pendingConvId: "\"8aff6f31-49b2-4441-9af2-0d5f4efbac6a\"")
        let detail = try JSONDecoder().decode(LessonDetail.self, from: Data(json.utf8))
        XCTAssertTrue(detail.pendingScore)
        XCTAssertEqual(detail.pendingScoreConversationId, "8aff6f31-49b2-4441-9af2-0d5f4efbac6a")
    }

    /// Payload cũ (pre-v2) không có 2 field → default false/nil, không throw.
    func testLessonDetailPendingScoreDefaultsWhenMissing() throws {
        let json = #"""
        {
          "id":"l1","lessonRef":"lesson.001",
          "intro":null,"introAudioUrl":null,"timeTalk":null,"timeQuiz":null,
          "scenario":{"id":"s1","title":"T","description":null,"backgroundImg":null},
          "level":{"code":"A1","label":"A1"},
          "missions":[],"vocabulary":[],"phrases":[],"questions":[]
        }
        """#
        let detail = try JSONDecoder().decode(LessonDetail.self, from: Data(json.utf8))
        XCTAssertFalse(detail.pendingScore)
        XCTAssertNil(detail.pendingScoreConversationId)
    }

    // MARK: - Scenario descriptionAudioUrl (§5.3)

    /// `descriptionAudioUrl` được decode đúng khi có trong payload.
    func testScenarioDescriptionAudioUrlDecodes() throws {
        let json = #"""
        {"id":"s1","title":"T","description":"Order coffee",
         "descriptionAudioUrl":"https://cdn.example/desc.mp3","backgroundImg":null}
        """#
        let s = try JSONDecoder().decode(Scenario.self, from: Data(json.utf8))
        XCTAssertEqual(s.descriptionAudioUrl, "https://cdn.example/desc.mp3")
    }

    /// Payload cũ không có field → default `nil`, không throw.
    func testScenarioDescriptionAudioUrlDefaultsNilWhenMissing() throws {
        let json = #"{"id":"s1","title":"T","description":null,"backgroundImg":null}"#
        let s = try JSONDecoder().decode(Scenario.self, from: Data(json.utf8))
        XCTAssertNil(s.descriptionAudioUrl)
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
        {"url":"https://cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com/iip505/20260525/abc/file.jpg?X-Amz-Signature=abc","path":"iip505/20260525/abc/file.jpg"}
        """#
        let resp = try JSONDecoder().decode(PresignedURLResponse.self, from: Data(json.utf8))
        XCTAssertEqual(resp.path, "iip505/20260525/abc/file.jpg")
        XCTAssertEqual(resp.url.host, "cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com")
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

    // MARK: - Rich User profile từ /auth/me (Section 10)

    func testUserDecodingRichAuthMeProfile() throws {
        // Payload tối giản hoá theo Section 10 — chứa tất cả block mới:
        // onboardingData (snake_case), learningPath, weeklyLessonsCompleted, pathVersion, ...
        let json = #"""
        {
          "id":"u1","deviceId":"d1","email":null,"displayName":"Alex","avatar":null,
          "nativeLocale":"vi","timezone":null,"lwRequired":22,
          "targetLanguageId":"tl1","currentLevelId":"cl1",
          "onboardingCompletedAt":"2026-05-22T04:39:04.566Z",
          "weeklyLessonsCompleted":2,
          "onboardingData":{
            "age":28,"accent":"british","topics":["technology","startup"],
            "persona":"motivational","user_name":"Alex","l1_language":"vi",
            "target_cefr":"C1","current_cefr":"A2","resolvedCefr":"A2",
            "deadline_weeks":16,"feedback_style":"constructive","targetLanguage":"en",
            "specific_target":"Improve English","lessons_per_week":12,"study_days_per_week":6
          },
          "metadata":null,
          "learningPath":{
            "pace":"aggressive","target":"Improve English for interviews",
            "lwRequired":22,"totalLessonsToTarget":30,"totalLessonsJourney":350,
            "lessonsPerDay":4,"selectedContexts":["Work"],
            "levelDistribution":{"A2":2,"B1":8},
            "user":{
              "name":"Alex","goal":"Improve English","l1Language":"vi",
              "lwRequired":22,"targetCefr":"C1","currentCefr":"A2",
              "deadlineWeeks":16,"targetLanguage":"en","studyDaysPerWeek":6
            },
            "lessons":[
              {"level":"A2","order":1,"phase":"Warm-up","topic":"HR","context":"Work",
               "lessonId":"l1","lessonRef":"lesson.002",
               "scenarioTitle":"HR phone screen","backgroundScenario":null}
            ],
            "checkpoints":[
              {"type":"phase_start","message":"Begin","atLesson":1}
            ],
            "first3Details":[]
          },
          "overallScoreCache":null,
          "pathVersion":8,"tokenVersion":0,
          "isActive":true,
          "createdAt":"2026-05-20T04:51:49.616Z",
          "updatedAt":"2026-05-22T04:39:04.567Z",
          "deletedAt":null
        }
        """#
        let user = try JSONDecoder().decode(User.self, from: Data(json.utf8))
        XCTAssertEqual(user.id, "u1")
        XCTAssertEqual(user.displayName, "Alex")
        XCTAssertEqual(user.lwRequired, 22)
        XCTAssertEqual(user.weeklyLessonsCompleted, 2)
        XCTAssertEqual(user.pathVersion, 8)
        XCTAssertEqual(user.tokenVersion, 0)
        XCTAssertNil(user.deletedAt)

        // onboardingData — snake_case keys decoded
        XCTAssertEqual(user.onboardingData?.userName, "Alex")
        XCTAssertEqual(user.onboardingData?.currentCEFR, "A2")
        XCTAssertEqual(user.onboardingData?.targetCEFR, "C1")
        XCTAssertEqual(user.onboardingData?.resolvedCEFR, "A2")
        XCTAssertEqual(user.onboardingData?.studyDaysPerWeek, 6)
        XCTAssertEqual(user.onboardingData?.lessonsPerWeek, 12)
        XCTAssertEqual(user.onboardingData?.l1Language, "vi")
        XCTAssertEqual(user.onboardingData?.targetLanguage, "en")

        // learningPath — sanity check
        let path = try XCTUnwrap(user.learningPath)
        XCTAssertEqual(path.pace, "aggressive")
        XCTAssertEqual(path.target, "Improve English for interviews")
        XCTAssertEqual(path.lwRequired, 22)
        XCTAssertEqual(path.totalLessonsToTarget, 30)
        XCTAssertEqual(path.totalLessonsJourney, 350)
        XCTAssertEqual(path.levelDistribution?["A2"], 2)
        XCTAssertEqual(path.user?.name, "Alex")
        XCTAssertEqual(path.user?.currentCefr, "A2")
        XCTAssertEqual(path.lessons?.first?.lessonRef, "lesson.002")
        XCTAssertEqual(path.checkpoints?.first?.atLesson, 1)
        XCTAssertEqual(path.first3Details?.count, 0)
    }

    func testUserDecodingThinLoginResponseStillWorks() throws {
        // /auth/login response không có các block mới — phải decode được không lỗi.
        let json = #"""
        {
          "id":"u2","deviceId":"d2","displayName":null,"nativeLocale":null,
          "targetLanguageId":null,"currentLevelId":null,"onboardingCompletedAt":null,
          "isActive":true,"createdAt":"2026-05-18T00:00:00.000Z"
        }
        """#
        let user = try JSONDecoder().decode(User.self, from: Data(json.utf8))
        XCTAssertEqual(user.id, "u2")
        XCTAssertNil(user.email)
        XCTAssertNil(user.lwRequired)
        XCTAssertNil(user.weeklyLessonsCompleted)
        XCTAssertNil(user.onboardingData)
        XCTAssertNil(user.learningPath)
    }

    func testPaginatedMessagesDecode() throws {
        let json = #"""
        {
          "items":[
            {"id":"m1","role":"user","content":"Hello, nice to meet you.",
             "audioUrl":"uploads/recording_001.mp3","createdAt":"2026-05-20T08:01:00.000Z",
             "providerMessageId":"msg_abc123"},
            {"id":"m2","role":"assistant",
             "content":"Nice to meet you too! Could you tell me a bit about your background?",
             "audioUrl":"https://static.apero.vn/ai-core-tts/20260520/abc123_0.mp3",
             "createdAt":"2026-05-20T08:01:05.000Z","providerMessageId":"msg_def456"}
          ],
          "total":12,"page":1,"limit":20
        }
        """#
        let p = try JSONDecoder().decode(PaginatedMessages.self, from: Data(json.utf8))
        XCTAssertEqual(p.total, 12)
        XCTAssertEqual(p.page, 1)
        XCTAssertEqual(p.limit, 20)
        XCTAssertEqual(p.items.count, 2)
        XCTAssertEqual(p.items[0].role, "user")
        XCTAssertEqual(p.items[0].audioUrl, "uploads/recording_001.mp3")
        XCTAssertEqual(p.items[1].role, "assistant")
        XCTAssertEqual(p.items[1].content, "Nice to meet you too! Could you tell me a bit about your background?")
    }

    func testConversationMessageNullableFields() throws {
        // Server có thể omit audioUrl / providerMessageId — phải decode được không lỗi.
        let json = #"{"id":"m1","role":"assistant","content":"Hi","audioUrl":null,"createdAt":null,"providerMessageId":null}"#
        let m = try JSONDecoder().decode(ConversationMessage.self, from: Data(json.utf8))
        XCTAssertEqual(m.id, "m1")
        XCTAssertEqual(m.role, "assistant")
        XCTAssertNil(m.audioUrl)
        XCTAssertNil(m.providerMessageId)
    }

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
