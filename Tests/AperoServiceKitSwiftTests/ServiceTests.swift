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

    // MARK: - LearningService

    func testListLessons() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":[
              {"id":"l1","lessonRef":"lesson.001","missions":[],"status":"AVAILABLE",
               "unlockedAt":"2026-01-01T00:00:00.000Z","completedAt":null,"lastScore":null,
               "scenario":{"id":"s1","title":"T","description":null,"backgroundImg":null},
               "context":{"id":"c1","name":"Ctx"},
               "topic":{"id":"t1","name":"Tpc"}}
            ]}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let lessons = try await learning.listLessons()
        XCTAssertEqual(lessons.count, 1)
        XCTAssertEqual(lessons.first?.status, .available)
    }

    func testCreateConversationReturnsId() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/conversations")
            XCTAssertEqual(req.httpMethod, "POST")
            // URLProtocol mock có thể không expose httpBodyStream — đọc qua httpBody nếu có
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
            {"statusCode":200,"data":{"id":"conv-abc"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let convId = try await learning.createConversation(lessonId: "l1")
        XCTAssertEqual(convId, "conv-abc")
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["lessonId"] as? String, "l1")
        }
    }

    func testScoreLessonUnwrapsNested() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/score")
            let body = #"""
            {"statusCode":200,"data":{"lesson_score":{
              "scores":{"L_score":82},
              "dims":{
                "D1":{"score":0.85,"label":"Pron"},"D2":{"score":0.78,"label":"Flu"},
                "D3":{"score":0.9,"label":"Gra"},"D4":{"score":0.8,"label":"Vocab"},
                "D5":{"score":0.75,"label":"Task"},"D6":{"score":0.88,"label":"Reg"}
              },
              "vocab_scores":{},"phrase_scores":{},"mission_scores":{},
              "weakest_sub_dim":null,"summary":[],"toptip":null
            }}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let score = try await learning.scoreLesson(conversationId: "conv-1")
        XCTAssertEqual(score.scores.lScore, 82)
    }

    func testRollingScoreFormatsDateQuery() async throws {
        var capturedURL: URL?
        MockURLProtocol.responder = { req in
            capturedURL = req.url
            let body = #"""
            {"statusCode":200,"data":{
              "computedAt":"2026-01-01T00:00:00.000Z","sessionCount":5,
              "overallScore":82,
              "d1PronunciationScore":85,"d2FluencyScore":78,"d3GrammarScore":90,
              "d4VocabularyScore":81,"d5TaskScore":77,"d6RegisterScore":87,
              "d1PronunciationFocus":null,"d2FluencyFocus":null,"d3GrammarFocus":null,
              "d4VocabularyFocus":null,"d5TaskFocus":null,"d6RegisterFocus":null
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP())
        let cal = Calendar(identifier: .gregorian)
        var comps = DateComponents()
        comps.year = 2026; comps.month = 5; comps.day = 1
        comps.timeZone = TimeZone(identifier: "UTC")
        let start = cal.date(from: comps)!
        comps.day = 18
        let end = cal.date(from: comps)!
        _ = try await learning.rollingScore(startDate: start, endDate: end)
        let q = capturedURL?.query ?? ""
        XCTAssertTrue(q.contains("startDate=2026-05-01"))
        XCTAssertTrue(q.contains("endDate=2026-05-18"))
    }

    // MARK: - UploadService

    func testPresignedURL() async throws {
        var capturedURL: URL?
        MockURLProtocol.responder = { req in
            capturedURL = req.url
            let body = #"""
            {"statusCode":200,"data":{"url":"https://s3.amazonaws.com/bucket/x?sig=1","key":"uploads/x.mp3","expiresIn":3600}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let upload = UploadService(http: makeHTTP())
        let resp = try await upload.presignedURL(fileName: "x.mp3", contentType: "audio/mpeg", size: 100)
        XCTAssertEqual(resp.key, "uploads/x.mp3")
        XCTAssertEqual(resp.expiresIn, 3600)
        let q = capturedURL?.query ?? ""
        XCTAssertTrue(q.contains("fileName=x.mp3"))
        XCTAssertTrue(q.contains("contentType=audio"))
        XCTAssertTrue(q.contains("size=100"))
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

    // MARK: - LearningService: onboarding

    func testOnboardingAssertsSuccess() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/onboarding")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = req.httpBody
            let body = #"{"statusCode":200,"data":null}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        try await learning.onboarding(.init(currentCEFR: .A1, userName: "Minh"))
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["user_name"] as? String, "Minh")
            XCTAssertEqual(json?["current_cefr"] as? String, "A1")
        }
    }

    // MARK: - LearningService: lessonDetail

    func testLessonDetail() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/lessons/lesson-001")
            let body = #"""
            {"statusCode":200,"data":{
              "id":"lesson-001","lesson_ref":"lesson.001","intro":"Welcome","time_talk":300,"time_quiz":120,
              "scenario":{"id":"s1","title":"Cafe","description":"Order coffee","background_img":null},
              "level":{"code":"A1","label":"Beginner"},
              "missions":[{"id":"m1","title":"Greet","intro":"Say hi"}],
              "vocabulary":[{"id":"v1","vocabulary_display":"Hello","word_type":"interjection","definition_target":null,"phonetic":"/həˈloʊ/","order":1}],
              "phrases":[{"id":"p1","text":"Good morning","audio_url":null,"order":1}],
              "questions":[{
                "id":"q1","type":"MCQ","order":1,"prompt":"Choose greeting","quiz_time":10,
                "payload":{"options":["Hello","Bye","Thanks","Sorry"],"correct_index":0}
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
        XCTAssertEqual(detail.level.code, "A1")
        XCTAssertEqual(detail.vocabulary.count, 1)
        XCTAssertEqual(detail.vocabulary[0].vocabularyDisplay, "Hello")
        XCTAssertEqual(detail.questions.count, 1)
        guard case .mcq(let options, let correctIndex) = detail.questions[0].payload else {
            XCTFail("Expected MCQ payload")
            return
        }
        XCTAssertEqual(options, ["Hello", "Bye", "Thanks", "Sorry"])
        XCTAssertEqual(correctIndex, 0)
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

    // MARK: - LearningService: quizEval

    func testQuizEvalWithMCQAnswer() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/quiz-eval")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = req.httpBody
            let body = #"""
            {"statusCode":200,"data":{
              "quiz_id":"q1","quiz_type":"MCQ","score":1.0,"feedback":"Correct!"
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let resp = try await learning.quizEval(
            conversationId: "conv-1",
            request: QuizEvalRequest(quizId: "q1", userAnswer: .index(0))
        )
        XCTAssertEqual(resp.quizId, "q1")
        XCTAssertEqual(resp.quizType, .mcq)
        XCTAssertEqual(resp.score, 1.0)
        XCTAssertEqual(resp.feedback, "Correct!")
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["quiz_id"] as? String, "q1")
            XCTAssertEqual(json?["user_answer"] as? Int, 0)
        }
    }

    func testQuizEvalWithTextAnswer() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            capturedBody = req.httpBody
            let body = #"""
            {"statusCode":200,"data":{
              "quiz_id":"q2","quiz_type":"READ_ALOUD","score":0.85,"feedback":null
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let resp = try await learning.quizEval(
            conversationId: "conv-1",
            request: QuizEvalRequest(quizId: "q2", userAnswer: .text("Hello world"))
        )
        XCTAssertEqual(resp.quizType, .readAloud)
        XCTAssertEqual(resp.score, 0.85)
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["user_answer"] as? String, "Hello world")
        }
    }

    // MARK: - LearningService: sessionTimeout

    func testSessionTimeoutLesson() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/conv-1/timeout")
            capturedBody = req.httpBody
            let body = #"""
            {"statusCode":200,"data":{"selected_quiz_ids":["q1","q2","q3"]}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let resp = try await learning.sessionTimeout(conversationId: "conv-1", type: .lesson)
        XCTAssertEqual(resp.selectedQuizIds, ["q1", "q2", "q3"])
        if let body = capturedBody {
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            XCTAssertEqual(json?["type"] as? String, "lesson")
        }
    }

    // MARK: - LearningService: progress

    func testProgress() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/progress")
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
        let progress = try await learning.progress()
        XCTAssertEqual(progress.totalLessons, 50)
        XCTAssertEqual(progress.completedLessons, 10)
        XCTAssertEqual(progress.progressPercent, 20)
        XCTAssertEqual(progress.currentLevel?.code, "A1")
    }

    // MARK: - LearningService: scoreOverall

    func testScoreOverall() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/learning/session/overall")
            XCTAssertEqual(req.httpMethod, "POST")
            let body = #"""
            {"statusCode":200,"data":{"overall_profile":{
              "estimated_cefr":"A2","D1":0.85,"D2":0.78,"D3":0.90,"D4":0.81,"D5":0.77,"D6":0.87,
              "strengths":["Grammar","Vocabulary"],"weaknesses":["Fluency"]
            }}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let learning = LearningService(http: makeHTTP(tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")))
        let profile = try await learning.scoreOverall()
        XCTAssertEqual(profile.estimatedCEFR, "A2")
        XCTAssertEqual(profile.d1, 0.85)
        XCTAssertEqual(profile.strengths, ["Grammar", "Vocabulary"])
        XCTAssertEqual(profile.weaknesses, ["Fluency"])
    }

    // MARK: - UploadService: uploadAudio + uploadFile

    func testUploadAudioReturnsKey() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/upload.mp3?sig=abc")!
        var putCapturedContentType: String?
        var putCapturedBody: Data?
        var requestCount = 0

        MockURLProtocol.responder = { req in
            requestCount += 1
            if requestCount == 1 {
                // Presigned URL request
                XCTAssertEqual(req.url?.path, "/v1/upload/presigned-url")
                let body = #"""
                {"statusCode":200,"data":{"url":"\#(presignedURL.absoluteString)","key":"uploads/audio.mp3","expiresIn":3600}}
                """#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, Data(body.utf8))
            } else {
                // PUT to presigned URL
                putCapturedContentType = req.value(forHTTPHeaderField: "Content-Type")
                putCapturedBody = req.httpBody
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, nil)
            }
        }

        let audioData = Data([0x01, 0x02, 0x03, 0x04])
        let upload = UploadService(http: makeHTTP())
        let key = try await upload.uploadAudio(
            data: audioData,
            fileName: "audio.mp3",
            contentType: "audio/mpeg"
        )
        XCTAssertEqual(key, "uploads/audio.mp3")
        XCTAssertEqual(requestCount, 2)
        XCTAssertEqual(putCapturedContentType, "audio/mpeg")
        XCTAssertEqual(putCapturedBody, audioData)
    }

    func testUploadFileReadsFromDisk() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/bucket/file.pdf?sig=xyz")!
        var requestCount = 0

        MockURLProtocol.responder = { req in
            requestCount += 1
            if requestCount == 1 {
                XCTAssertEqual(req.url?.path, "/v1/upload/presigned-url")
                let body = #"""
                {"statusCode":200,"data":{"url":"\#(presignedURL.absoluteString)","key":"uploads/doc.pdf","expiresIn":3600}}
                """#
                let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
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
        let key = try await upload.uploadFile(fileURL: tempFile, contentType: "application/pdf")
        XCTAssertEqual(key, "uploads/doc.pdf")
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
}
