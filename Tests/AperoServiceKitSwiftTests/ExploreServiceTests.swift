import XCTest
@testable import AperoServiceKitSwift

final class ExploreServiceTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    private func makeHTTP() -> HTTPClient {
        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: TokenStore(accessToken: "a1", refreshToken: "r1")
        )
        return HTTPClient(config: config)
    }

    // MARK: - listContexts

    func testListContextsReturnsArray() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/explore/contexts")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"data":[
              {"id":"c1","slug":"context.001","name":"Work","order":1,
               "thumbnailUrl":"https://cdn/work.png","topicCount":5,"progressPercent":1},
              {"id":"c2","slug":"context.002","name":"Daily Life","order":2,
               "thumbnailUrl":null,"topicCount":5,"progressPercent":0}
            ]}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        let contexts = try await explore.listContexts()
        XCTAssertEqual(contexts.count, 2)
        XCTAssertEqual(contexts[0].name, "Work")
        XCTAssertEqual(contexts[0].thumbnailUrl, "https://cdn/work.png")
        XCTAssertEqual(contexts[0].progressPercent, 1)
        XCTAssertNil(contexts[1].thumbnailUrl)
    }

    // MARK: - listTopics

    func testListTopicsWithoutLevelOmitsQuery() async throws {
        var capturedQuery: String?
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/explore/contexts/c1/topics")
            capturedQuery = req.url?.query
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(#"{"statusCode":200,"data":[]}"#.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        _ = try await explore.listTopics(contextId: "c1")
        XCTAssertNil(capturedQuery, "Không có level → URL không nên có query")
    }

    func testListTopicsWithLevelB1AppendsQuery() async throws {
        var capturedURL: URL?
        MockURLProtocol.responder = { req in
            capturedURL = req.url
            let body = #"""
            {"statusCode":200,"data":[{
              "id":"t1","slug":"hr_recruitment","name":"HR & Recruitment","order":1,
              "progressPercent":33,
              "scenarios":[{
                "id":"sc1","title":"Tech HR phone screen","description":"...",
                "backgroundImg":"https://cdn/x.png",
                "completedCount":2,"totalCount":6,"progressPercent":33,
                "state":"resume",
                "availableLessons":[
                  {"lessonId":"l1","cefr":"A1","cefrOrder":1,"done":true,"recommended":false},
                  {"lessonId":"l2","cefr":"B1","cefrOrder":3,"done":false,"recommended":true}
                ]
              }]
            }]}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        let topics = try await explore.listTopics(contextId: "c1", level: .B1)

        let query = try XCTUnwrap(capturedURL?.query)
        XCTAssertTrue(query.contains("level=B1"), "URL phải chứa level=B1, got \(query)")

        XCTAssertEqual(topics.count, 1)
        let scenario = topics[0].scenarios[0]
        XCTAssertEqual(scenario.state, .resume)
        XCTAssertEqual(scenario.availableLessons[0].cefr, .A1)
        XCTAssertTrue(scenario.availableLessons[1].recommended)
    }

    func testListTopicsDecodesStartOverState() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":200,"data":[{
              "id":"t1","slug":"x","name":"X","order":1,"progressPercent":100,
              "scenarios":[{
                "id":"sc1","title":"S","description":null,"backgroundImg":null,
                "completedCount":6,"totalCount":6,"progressPercent":100,
                "state":"start_over","availableLessons":[]
              }]
            }]}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        let topics = try await explore.listTopics(contextId: "c1")
        XCTAssertEqual(topics[0].scenarios[0].state, .startOver)
    }

    // MARK: - resetScenario

    func testResetScenarioReturnsSuccess() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/explore/scenarios/sc-1/reset")
            XCTAssertEqual(req.httpMethod, "POST")
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(#"{"statusCode":200,"data":{"success":true}}"#.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        let result = try await explore.resetScenario(scenarioId: "sc-1")
        XCTAssertTrue(result.success)
    }

    func testResetScenarioNotFound404() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":404,"message":"Scenario not found","errorCode":"ERR24",
             "timestamp":"2026-05-26T08:00:00.000Z","path":"/api/v1/explore/scenarios/x/reset"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        do {
            _ = try await explore.resetScenario(scenarioId: "x")
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 404)
            XCTAssertEqual(errorCode, "ERR24")
        }
    }

    func testResetScenarioConflict400() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":400,"message":"Active session exists","errorCode":"ERR100",
             "timestamp":"2026-05-26T08:00:00.000Z","path":"/api/v1/explore/scenarios/sc/reset"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let explore = ExploreService(http: makeHTTP())
        do {
            _ = try await explore.resetScenario(scenarioId: "sc")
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
}
