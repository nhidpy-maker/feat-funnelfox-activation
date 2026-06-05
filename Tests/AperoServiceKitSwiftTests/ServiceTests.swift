import XCTest
@testable import AperoServiceKitSwift

final class ServiceTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    private func makeHTTP(
        tokenStore: TokenStore = TokenStore()
    ) -> HTTPClient {
        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
        )
        return HTTPClient(config: config)
    }

    // MARK: - AuthService

    func testLoginUpdatesTokenStore() async throws {
        let tokenStore = TokenStore()
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/login")
            XCTAssertEqual(req.httpMethod, "POST")
            let body = #"""
            {"statusCode":200,"data":{"accessToken":"a1","refreshToken":"r1","user":{
              "id":"u1","deviceId":"d1","displayName":null,"nativeLocale":null,
              "targetLanguageId":null,"currentLevelId":null,"onboardingCompletedAt":null,
              "isActive":true,"createdAt":"2026-05-19T00:00:00.000Z"
            }}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: tokenStore)
        let auth = AuthService(http: http)
        let resp = try await auth.login(deviceId: "d1")
        XCTAssertEqual(resp.accessToken, "a1")
        XCTAssertEqual(resp.user.id, "u1")
        let storedAccess = await tokenStore.accessToken
        let storedRefresh = await tokenStore.refreshToken
        XCTAssertEqual(storedAccess, "a1")
        XCTAssertEqual(storedRefresh, "r1")
    }

    func testRefreshUsesRefreshTokenInHeader() async throws {
        let tokenStore = TokenStore(accessToken: "old-a", refreshToken: "r-1")
        var capturedAuth: String?
        MockURLProtocol.responder = { req in
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            let body = #"""
            {"statusCode":200,"data":{"accessToken":"a2","refreshToken":"r2"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: tokenStore)
        let auth = AuthService(http: http)
        let resp = try await auth.refresh()
        XCTAssertEqual(capturedAuth, "Bearer r-1")
        XCTAssertEqual(resp.accessToken, "a2")
        let storedAccess = await tokenStore.accessToken
        XCTAssertEqual(storedAccess, "a2")
    }

    func testRefreshThrowsUnauthorizedWhenNoRefreshToken() async throws {
        let tokenStore = TokenStore()
        let http = makeHTTP(tokenStore: tokenStore)
        let auth = AuthService(http: http)
        do {
            _ = try await auth.refresh()
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .unauthorized = error else {
                XCTFail("Expected .unauthorized, got \(error)")
                return
            }
        }
    }

    // MARK: - LearningService: listLessons (paginated)

    func testListLessonsPaginated() async throws {
        var capturedURL: URL?
        MockURLProtocol.responder = { req in
            capturedURL = req.url
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":{
              "data":[
                {"id":"l1","lessonRef":"lesson.001","missions":[],"status":"AVAILABLE",
                 "unlockedAt":"2026-01-01T00:00:00.000Z","completedAt":null,"lastScore":null,
                 "scenario":{"id":"s1","title":"T","description":null,"backgroundImg":null},
                 "context":{"id":"c1","name":"Ctx"},"topic":{"id":"t1","name":"Tpc"}}
              ],
              "total":1,"page":2,"limit":5
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let page = try await learning.listLessons(page: 2, limit: 5)
        XCTAssertEqual(page.data.count, 1)
        XCTAssertEqual(page.total, 1)
        XCTAssertEqual(page.page, 2)
        XCTAssertEqual(page.limit, 5)
        XCTAssertEqual(page.data.first?.status, .available)
        let q = capturedURL?.query ?? ""
        XCTAssertTrue(q.contains("page=2"))
        XCTAssertTrue(q.contains("limit=5"))
    }

    // MARK: - LearningService: createConversation (HTTP 201, extended response)

    func testCreateConversationReturnsExtendedResponse() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/conversations")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = req.httpBody ?? req.httpBodyStream.flatMap { stream -> Data? in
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
            let body = #"""
            {"statusCode":201,"data":{
              "id":"conv-abc","title":"Lesson session","lessonId":"l1",
              "providerThreadId":"thread_xyz","userId":"u1",
              "createdAt":"2026-05-19T10:00:00.000Z","updatedAt":"2026-05-19T10:00:00.000Z"
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let conv = try await learning.createConversation(lessonId: "l1")
        XCTAssertEqual(conv.id, "conv-abc")
        XCTAssertEqual(conv.title, "Lesson session")
        XCTAssertEqual(conv.providerThreadId, "thread_xyz")
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["lessonId"] as? String, "l1")
        }
    }

    func testCreateConversationWithExploreSourceEncodesSourceField() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            capturedBody = req.httpBody ?? req.httpBodyStream.flatMap { stream -> Data? in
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
            let body = #"""
            {"statusCode":201,"data":{"id":"conv-2","lessonId":"l1"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        _ = try await learning.createConversation(lessonId: "l1", source: .explore)

        let json = try XCTUnwrap(
            (capturedBody.flatMap { try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        )
        XCTAssertEqual(json["lessonId"] as? String, "l1")
        XCTAssertEqual(json["source"] as? String, "EXPLORE")
        XCTAssertNil(json["title"], "title nil phải bị omit khỏi body")
        XCTAssertEqual(json.count, 2)
    }

    // MARK: - LearningService: scoreLesson (API v2 — section 5.8 nested shape)

    func testScoreLessonUnwrapsLessonScore() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/score")
            let body = #"""
            {"statusCode":201,"data":{
              "lessonScore":{
                "lessonId":"lesson.001",
                "scores":{"VScore":70,"PScore":33.33,"MScore":66.67,"LScore":59.17},
                "count":{
                  "vocabCompleted":4,"vocabTotal":5,
                  "phraseCompleted":1,"phraseTotal":3,
                  "missionCompleted":2,"missionTotal":3,
                  "topMistakesTotal":1
                },
                "dims":{
                  "D1":{"D1a":0,"D1b":0,"D1c":0,"score":0},
                  "D2":{"D2a":0,"D2b":0,"D2c":0,"score":0},
                  "D3":{"D3a":80,"D3b":80,"score":80},
                  "D4":{"D4a":80,"D4b":80,"score":80},
                  "D5":{"D5a":33,"D5b":50,"score":42},
                  "D6":{"D6a":90,"D6b":90,"score":90}
                },
                "vocabScores":{"hello":1,"name":1},
                "phraseScores":{"Hello, nice to meet you":1},
                "missionScores":{"Introduce yourself":1},
                "weakestDim":"D1","weakestSubDim":"D1a",
                "summary":["Excellent grammar."],
                "toptip":"Focus on completing all parts.",
                "topMistakes":[{"wrong":"I am work","correct":"I work"}]
              },
              "lesson":{"scenarioTitle":"HR Phone Screen","contextName":"Work","topicName":"Job Hunting","level":"A2"},
              "nextLesson":{"lessonId":"uuid-next","scenarioTitle":"HR Phone Screen","contextName":"Work","topicName":"Job Hunting","level":"B1"}
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let score = try await learning.scoreLesson(conversationId: "conv-1")
        XCTAssertEqual(score.lessonScore.lessonId, "lesson.001")
        XCTAssertEqual(score.lessonScore.scores.lScore, 59.17, accuracy: 0.001)
        XCTAssertEqual(score.lessonScore.dims.d3.score, 80, accuracy: 0.001)
        XCTAssertEqual(score.lessonScore.count.missionCompleted, 2)
        XCTAssertEqual(score.lessonScore.topMistakes.first?.correct, "I work")
        XCTAssertEqual(score.lesson?.level, "A2")
        XCTAssertEqual(score.nextLesson?.lessonId, "uuid-next")
    }

    func testScoreLessonAcceptsNullNextLesson() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-end/score")
            let body = #"""
            {"statusCode":201,"data":{
              "lessonScore":{
                "lessonId":"lesson.999",
                "scores":{"VScore":90,"PScore":85,"MScore":80,"LScore":85},
                "count":{
                  "vocabCompleted":5,"vocabTotal":5,
                  "phraseCompleted":3,"phraseTotal":3,
                  "missionCompleted":3,"missionTotal":3,
                  "topMistakesTotal":0
                },
                "dims":{
                  "D1":{"D1a":80,"D1b":80,"D1c":80,"score":80},
                  "D2":{"D2a":80,"D2b":80,"D2c":80,"score":80},
                  "D3":{"D3a":90,"D3b":90,"score":90},
                  "D4":{"D4a":90,"D4b":90,"score":90},
                  "D5":{"D5a":85,"D5b":85,"score":85},
                  "D6":{"D6a":95,"D6b":95,"score":95}
                },
                "vocabScores":{},
                "phraseScores":{},
                "missionScores":{},
                "weakestDim":null,"weakestSubDim":null,
                "summary":["All targets met."],
                "toptip":null,
                "topMistakes":[]
              },
              "lesson":{"scenarioTitle":"Final scenario","contextName":"Work","topicName":"Wrap-up","level":"C2"},
              "nextLesson":null
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let score = try await learning.scoreLesson(conversationId: "conv-end")
        XCTAssertNil(score.nextLesson, "nextLesson phải nil khi backend trả null (LP đã xong / Explore C2)")
        XCTAssertEqual(score.lesson?.scenarioTitle, "Final scenario")
        XCTAssertEqual(score.lessonScore.scores.lScore, 85, accuracy: 0.001)
        XCTAssertNil(score.lessonScore.weakestDim)
        XCTAssertNil(score.lessonScore.toptip)
    }

    // MARK: - UploadService

    func testPresignedURL() async throws {
        var capturedURL: URL?
        MockURLProtocol.responder = { req in
            capturedURL = req.url
            let body = #"""
            {"statusCode":201,"data":{"url":"https://cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com/iip505/20260525/abc/x.mp3?sig=1","path":"iip505/20260525/abc/x.mp3"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let upload = UploadService(http: makeHTTP())
        let resp = try await upload.presignedURL(fileName: "x.mp3", contentType: "audio/mpeg", expiresIn: 3600)
        XCTAssertEqual(resp.path, "iip505/20260525/abc/x.mp3")
        let q = capturedURL?.query ?? ""
        XCTAssertTrue(q.contains("fileName=x.mp3"))
        XCTAssertTrue(q.contains("contentType=audio"))
        XCTAssertTrue(q.contains("expiresIn=3600"))
    }

    // MARK: - AuthService: me + logout

    func testMeReturnsUser() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/me")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":{
              "id":"u1","deviceId":"d1","displayName":"Test User","nativeLocale":"vi",
              "targetLanguageId":"en","currentLevelId":"A2","onboardingCompletedAt":"2026-05-01T00:00:00.000Z",
              "isActive":true,"createdAt":"2026-01-01T00:00:00.000Z"
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        let user = try await auth.me()
        XCTAssertEqual(user.id, "u1")
        XCTAssertEqual(user.displayName, "Test User")
        XCTAssertEqual(user.nativeLocale, "vi")
        XCTAssertTrue(user.isActive)
    }

    func testLogout() async throws {
        var capturedMethod: String?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/auth/logout")
            capturedMethod = req.httpMethod
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, nil)
        }
        let http = makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        let auth = AuthService(http: http)
        try await auth.logout()
        XCTAssertEqual(capturedMethod, "POST")
    }

    // MARK: - LearningService: onboarding (API v2 trả full path)

    func testOnboardingReturnsLearningPath() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/onboarding")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = req.httpBody
            let body = #"""
            {"statusCode":200,"data":{
              "user":{"name":"Minh","currentCefr":"B1","targetCefr":"C1",
                "goal":"Interview prep","deadline":"2 months","deadlineWeeks":9,
                "l1Language":"vi","targetLanguage":"en","studyDaysPerWeek":5,"lwRequired":3},
              "totalLessonsToTarget":30,"totalLessonsJourney":150,
              "lwRequired":3,"lessonsPerDay":1,
              "selectedContexts":["Work"],"pace":"normal",
              "levelDistribution":{"B1":11,"B2":10,"C1":9},
              "lessons":[{"order":1,"lessonRef":"lesson.003","lessonId":"abc",
                "level":"B1","phase":"Warm-up","context":"Work","topic":"HR",
                "scenarioTitle":"HR screen","backgroundScenario":null}],
              "checkpoints":[{"atLesson":1,"type":"phase_start","message":"Kickoff"}],
              "first3Details":[{
                "order":1,"lessonRef":"lesson.003","setup":"You are HR.",
                "level":"B1","scenarioTitle":"HR screen","scenarioDescription":"Today...",
                "timeTalk":420,"timeQuiz":210,
                "contextName":"Work","topicName":"HR","introLesson":"Hi Minh!",
                "missions":[{"missionRef":"m.003","title":"Describe","intro":null,"order":1}],
                "vocabularies":[{"vocabRef":"v.003","vocabularyDisplay":"experience",
                  "wordType":"noun","definitionTarget":"knowledge","phonetic":"/ɪkˈspɪəriəns/",
                  "definitionNative":"kinh nghiệm","audioUrl":null}],
                "phrases":[{"phraseRef":"p.003","text":"I have experience.",
                  "meaningTarget":"share","meaningNative":"Tôi có kinh nghiệm.",
                  "context":null,"phraseAudio":null}]
              }]
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(
            http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1"))
        )
        let path = try await learning.onboarding(
            .init(currentCEFR: .A1, l1Language: .vi, targetLanguage: "en", userName: "Minh")
        )
        XCTAssertEqual(path.user.name, "Minh")
        XCTAssertEqual(path.user.targetLanguage, "en")
        XCTAssertEqual(path.totalLessonsToTarget, 30)
        XCTAssertEqual(path.lessons.count, 1)
        XCTAssertEqual(path.lessons[0].lessonRef, "lesson.003")
        XCTAssertEqual(path.checkpoints.first?.type, "phase_start")
        XCTAssertEqual(path.first3Details.first?.vocabularies.first?.vocabularyDisplay, "experience")
        XCTAssertEqual(path.first3Details.first?.phrases.first?.text, "I have experience.")
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["user_name"] as? String, "Minh")
            XCTAssertEqual(json?["current_cefr"] as? String, "A1")
            XCTAssertEqual(json?["l1_language"] as? String, "vi")
            XCTAssertEqual(json?["targetLanguage"] as? String, "en")
        }
    }

    // MARK: - LearningService: lessonDetail (API v2 — camelCase keys)

    func testLessonDetail() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons/lesson-001")
            let body = #"""
            {"statusCode":200,"data":{
              "id":"lesson-001","lessonRef":"lesson.001","intro":"Welcome",
              "introAudioUrl":"https://cdn.example/intro.mp3",
              "timeTalk":300,"timeQuiz":120,
              "scenario":{"id":"s1","title":"Cafe","description":"Order coffee","descriptionAudioUrl":"https://cdn.example/desc.mp3","backgroundImg":null},
              "level":{"code":"A1","label":"Beginner"},
              "missions":[{"id":"m1","title":"Greet","intro":"Say hi","introAudioUrl":null,"order":1}],
              "vocabulary":[{"id":"v1","vocabularyDisplay":"Hello","wordType":"interjection",
                "definitionTarget":null,"phonetic":"/həˈloʊ/","audioUrl":"https://cdn/h.mp3","order":1}],
              "phrases":[{"id":"p1","text":"Good morning","audioUrl":null,"order":1}],
              "questions":[{
                "id":"quiz.001","type":"MCQ","order":1,"prompt":"Choose greeting","quizTime":10,
                "payload":{"options":["Hello","Bye","Thanks","Sorry"],"correctIndex":0}
              }]
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let detail = try await learning.lessonDetail(id: "lesson-001")
        XCTAssertEqual(detail.id, "lesson-001")
        XCTAssertEqual(detail.intro, "Welcome")
        XCTAssertEqual(detail.introAudioUrl, "https://cdn.example/intro.mp3")
        XCTAssertEqual(detail.scenario.descriptionAudioUrl, "https://cdn.example/desc.mp3")
        XCTAssertEqual(detail.level.code, "A1")
        XCTAssertEqual(detail.vocabulary.count, 1)
        XCTAssertEqual(detail.vocabulary[0].vocabularyDisplay, "Hello")
        XCTAssertEqual(detail.vocabulary[0].audioUrl, "https://cdn/h.mp3")
        XCTAssertEqual(detail.questions.count, 1)
        guard case .mcq(let options, let correctIndex) = detail.questions[0].payload else {
            XCTFail("Expected MCQ payload")
            return
        }
        XCTAssertEqual(options, ["Hello", "Bye", "Thanks", "Sorry"])
        XCTAssertEqual(correctIndex, 0)
    }

    func testLessonDetailExploreSource() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons/lesson-001")
            let comps = URLComponents(url: req.url!, resolvingAgainstBaseURL: false)
            XCTAssertEqual(comps?.queryItems?.first { $0.name == "source" }?.value, "explore")
            let body = #"""
            {"statusCode":200,"data":{
              "id":"lesson-001","lessonRef":"lesson.001","intro":"Welcome",
              "introAudioUrl":null,"timeTalk":null,"timeQuiz":null,
              "scenario":{"id":"s1","title":"Cafe","description":"Order coffee","backgroundImg":null},
              "level":{"code":"A1","label":"Beginner"},
              "missions":[],"vocabulary":[],"phrases":[],"questions":[]
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let detail = try await learning.lessonDetail(id: "lesson-001", source: .explore)
        XCTAssertEqual(detail.id, "lesson-001")
    }

    // MARK: - LearningService: lessonScoreHistory

    func testLessonScoreHistory() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons/l1/scores")
            let body = #"""
            {"statusCode":200,"data":[
              {"id":"sc1","overallScore":85,"d1Pronunciation":88,"d2Fluency":82,"d3Grammar":90,
               "d4Vocabulary":81,"d5Task":77,"d6Register":87,"wordCorrect":10,"wordTotal":12,
               "phraseCorrect":3,"phraseTotal":4,"missionCompleted":2,"missionTotal":3,
               "summary":["Good job"],"topTip":"Practice more","createdAt":"2026-05-19T00:00:00.000Z"}
            ]}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let history = try await learning.lessonScoreHistory(lessonId: "l1")
        XCTAssertEqual(history.count, 1)
        XCTAssertEqual(history[0].overallScore, 85)
        XCTAssertEqual(history[0].wordCorrect, 10)
        XCTAssertEqual(history[0].topTip, "Practice more")
    }

    // MARK: - LearningService: quizEval (API v2 camelCase + new fields)

    func testQuizEvalWithMCQAnswer() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/quiz-eval")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = req.httpBody
            let body = #"""
            {"statusCode":200,"data":{
              "quizId":"quiz.001","quizType":"MCQ","score":1.0,"feedback":"Correct!",
              "quizCompleted":1,"quizTotal":3,"allQuizCompleted":false
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let resp = try await learning.quizEval(
            conversationId: "conv-1",
            request: QuizEvalRequest(quizId: "quiz.001", userAnswer: .index(0))
        )
        XCTAssertEqual(resp.quizId, "quiz.001")
        XCTAssertEqual(resp.quizType, .mcq)
        XCTAssertEqual(resp.score, 1.0)
        XCTAssertEqual(resp.feedback, "Correct!")
        XCTAssertEqual(resp.quizCompleted, 1)
        XCTAssertEqual(resp.quizTotal, 3)
        XCTAssertFalse(resp.allQuizCompleted)
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["quizId"] as? String, "quiz.001")
            XCTAssertEqual(json?["userAnswer"] as? Int, 0)
        }
    }

    func testQuizEvalWithTextAnswer() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            capturedBody = req.httpBody
            let body = #"""
            {"statusCode":200,"data":{
              "quizId":"quiz.002","quizType":"READ_ALOUD","score":0.85,"feedback":null,
              "quizCompleted":2,"quizTotal":3,"allQuizCompleted":false
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let resp = try await learning.quizEval(
            conversationId: "conv-1",
            request: QuizEvalRequest(quizId: "quiz.002", userAnswer: .text("Hello world"))
        )
        XCTAssertEqual(resp.quizType, .readAloud)
        XCTAssertEqual(resp.score, 0.85)
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["userAnswer"] as? String, "Hello world")
        }
    }

    // MARK: - LearningService: lessonStats (replaces v1 progress)

    func testLessonStats() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lesson-stats")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":{
              "totalLessons":50,"completedLessons":10,"availableLessons":5,"lockedLessons":35,
              "progressPercent":20,"currentLevel":{"code":"A1","label":"Beginner"}
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let stats = try await learning.lessonStats()
        XCTAssertEqual(stats.totalLessons, 50)
        XCTAssertEqual(stats.completedLessons, 10)
        XCTAssertEqual(stats.progressPercent, 20)
        XCTAssertEqual(stats.currentLevel?.code, "A1")
    }

    // MARK: - LearningService: dashboard (new in v2)

    func testDashboard() async throws {
        var capturedURL: URL?
        MockURLProtocol.responder = { req in
            capturedURL = req.url
            XCTAssertEqual(req.url?.path, "/v1/learning/dashboard")
            let body = #"""
            {"statusCode":200,"data":{
              "status":"Active",
              "qualityScore":[{"date":"2026-05-13","avgScore":78}],
              "learningTime":{"period":"week","entries":[
                {"label":"Mon","date":"2026-05-13","durationMinutes":15}
              ],"totalMinutes":15,"avgMinutes":15},
              "overallScore":null
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let d = try await learning.dashboard(days: 14, period: .month)
        XCTAssertEqual(d.status, .active)
        XCTAssertEqual(d.qualityScore.first?.avgScore ?? -1, 78, accuracy: 0.001)
        XCTAssertNil(d.overallScore)
        let q = capturedURL?.query ?? ""
        XCTAssertTrue(q.contains("days=14"))
        XCTAssertTrue(q.contains("period=month"))
    }

    // MARK: - LearningService: currentLesson (new in v2)

    func testCurrentLessonWhenAvailable() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/current-lesson")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":{"lesson":{
              "id":"l1","lessonRef":"lesson.001","missions":[],"status":"AVAILABLE",
              "unlockedAt":"2026-05-19T06:52:56.218Z","completedAt":null,"lastScore":null,
              "scenario":{"id":"s1","title":"S","description":null,"backgroundImg":null},
              "context":{"id":"c1","name":"Ctx"},"topic":{"id":"t1","name":"Tpc"}
            }}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let lesson = try await learning.currentLesson()
        XCTAssertEqual(lesson?.id, "l1")
        XCTAssertEqual(lesson?.status, .available)
    }

    func testCurrentLessonReturnsNilBeforeOnboarding() async throws {
        MockURLProtocol.responder = { req in
            let body = #"{"statusCode":200,"data":{"lesson":null}}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let lesson = try await learning.currentLesson()
        XCTAssertNil(lesson)
    }

    // MARK: - LearningService: quizList + quizDetail (new in v2)

    func testQuizList() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/quizzes")
            let body = #"""
            {"statusCode":200,"data":[
              {"id":"quiz.001","type":"MCQ","order":1,"prompt":"pick","quizTime":20,
               "payload":{"options":["a","b"],"correctIndex":0}},
              {"id":"quiz.002","type":"READ_ALOUD","order":2,"prompt":null,"quizTime":30,
               "payload":{"promptDisplay":"Hi","options":[]}}
            ]}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let quizzes = try await learning.quizList(conversationId: "conv-1")
        XCTAssertEqual(quizzes.count, 2)
        XCTAssertEqual(quizzes[0].id, "quiz.001")
        XCTAssertEqual(quizzes[1].type, .readAloud)
    }

    func testQuizDetailStartsTimer() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/quizzes/quiz.001")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":{
              "id":"quiz.001","type":"MCQ","order":1,"prompt":"pick","quizTime":30,
              "payload":{"options":["a","b","c"],"correctIndex":1}
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let q = try await learning.quizDetail(conversationId: "conv-1", quizId: "quiz.001")
        XCTAssertEqual(q.id, "quiz.001")
        XCTAssertEqual(q.quizTime, 30)
    }

    // MARK: - UploadService: uploadAudio + uploadFile

    func testUploadAudioReturnsPath() async throws {
        let presignedURL = URL(string: "https://cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com/iip505/20260525/abc/audio.mp3?sig=abc")!
        var putCapturedContentType: String?
        var putCapturedURL: URL?
        var requestCount = 0

        MockURLProtocol.responder = { req in
            requestCount += 1
            if requestCount == 1 {
                XCTAssertEqual(req.url?.path, "/v1/upload/presigned-url")
                let body = #"""
                {"statusCode":201,"data":{"url":"\#(presignedURL.absoluteString)","path":"iip505/20260525/abc/audio.mp3"}}
                """#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            } else {
                putCapturedContentType = req.value(forHTTPHeaderField: "Content-Type")
                putCapturedURL = req.url
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, nil)
            }
        }

        let audioData = Data([0x01, 0x02, 0x03, 0x04])
        let upload = UploadService(http: makeHTTP())
        let path = try await upload.uploadAudio(
            data: audioData,
            fileName: "audio.mp3",
            contentType: "audio/mpeg"
        )
        XCTAssertEqual(path, "iip505/20260525/abc/audio.mp3")
        XCTAssertEqual(requestCount, 2)
        XCTAssertEqual(putCapturedContentType, "audio/mpeg")
        XCTAssertEqual(putCapturedURL, presignedURL)
    }

    func testUploadFileReadsFromDisk() async throws {
        let presignedURL = URL(string: "https://cdn-dev-static-aperovn.s3.ap-southeast-1.amazonaws.com/iip505/20260525/abc/doc.pdf?sig=xyz")!
        var requestCount = 0

        MockURLProtocol.responder = { req in
            requestCount += 1
            if requestCount == 1 {
                XCTAssertEqual(req.url?.path, "/v1/upload/presigned-url")
                let body = #"""
                {"statusCode":201,"data":{"url":"\#(presignedURL.absoluteString)","path":"iip505/20260525/abc/doc.pdf"}}
                """#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            } else {
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, nil)
            }
        }

        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("test_upload.pdf")
        let fileData = Data([0x10, 0x20, 0x30])
        try fileData.write(to: tempFile)
        defer { try? FileManager.default.removeItem(at: tempFile) }

        let upload = UploadService(http: makeHTTP())
        let path = try await upload.uploadFile(fileURL: tempFile, contentType: "application/pdf")
        XCTAssertEqual(path, "iip505/20260525/abc/doc.pdf")
        XCTAssertEqual(requestCount, 2)
    }

    func testUploadFileThrowsWhenFileNotFound() async throws {
        let upload = UploadService(http: makeHTTP())
        let nonExistentURL = URL(fileURLWithPath: "/tmp/does_not_exist_xyz.pdf")
        do {
            _ = try await upload.uploadFile(fileURL: nonExistentURL, contentType: "application/pdf")
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .encodingFailed = error else {
                XCTFail("Expected .encodingFailed, got \(error)")
                return
            }
        }
    }

    // MARK: - Error mapping (SDK_TODO_v2 §4)

    /// `POST /learning/session/:id/quiz-eval` trả 408 + ERR105 khi `timeQuiz` hết hạn.
    func testQuizEvalTimeExpiredMapsToERR105() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/quiz-eval")
            let body = #"""
            {"statusCode":408,"message":"Quiz time expired",
             "errorCode":"ERR105","timestamp":"2026-05-26T08:00:00.000Z",
             "path":"/api/v1/learning/session/conv-1/quiz-eval"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 408, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        do {
            _ = try await learning.quizEval(
                conversationId: "conv-1",
                request: QuizEvalRequest(quizId: "q1", userAnswer: .text("answer"))
            )
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 408)
            XCTAssertEqual(errorCode, "ERR105")
        }
    }

    /// `GET /learning/lessons/:id` trả 403 + ERR107 khi lesson đang LOCKED.
    func testLessonLockedMapsToERR107() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons/lesson-locked")
            let body = #"""
            {"statusCode":403,"message":"Lesson is locked",
             "errorCode":"ERR107","timestamp":"2026-05-26T08:00:00.000Z",
             "path":"/api/v1/learning/lessons/lesson-locked"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 403, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        do {
            _ = try await learning.lessonDetail(id: "lesson-locked")
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 403)
            XCTAssertEqual(errorCode, "ERR107")
        }
    }
}
