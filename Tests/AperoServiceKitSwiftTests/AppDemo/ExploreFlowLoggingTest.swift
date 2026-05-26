import AperoServiceKitSwift
import XCTest

/// E2E test cho Explore flow (§11): login → listContexts → listTopics → resetScenario
/// → createConversation(source: .explore).
///
/// Set `RUN_INTEGRATION=1` để chạy (gọi server thật `dev.aperogroup.ai`).
/// File log mặc định ghi vào `<package_root>/apero-explore.log`
/// (override qua env `APERO_EXPLORE_LOG_PATH`).
final class ExploreFlowLoggingTest: XCTestCase {

    private var client: ApeClient!
    private var logger: FlowLogger!

    override func setUp() async throws {
        try await super.setUp()
        try XCTSkipIf(
            ProcessInfo.processInfo.environment["RUN_INTEGRATION"] == nil,
            "Set RUN_INTEGRATION=1 để chạy test này (gọi server thật)"
        )

        let logPath = ProcessInfo.processInfo.environment["APERO_EXPLORE_LOG_PATH"]
            ?? FileManager.default.currentDirectoryPath + "/apero-explore.log"
        let logURL = URL(fileURLWithPath: logPath)
        self.logger = FlowLogger(fileURL: logURL)
        FlowLoggingURLProtocol.logger = self.logger
        print("📝 Explore log file: \(logURL.path)")

        let cfg = URLSessionConfiguration.ephemeral
        cfg.protocolClasses = [FlowLoggingURLProtocol.self]
        cfg.timeoutIntervalForRequest = 60
        cfg.timeoutIntervalForResource = 120

        let apeConfig = ApeConfig(
            baseURL: URL(string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/")!,
            sessionConfiguration: cfg,
            tokenRefresher: nil
        )
        self.client = ApeClient(config: apeConfig)
    }

    override func tearDown() async throws {
        logger?.close()
        FlowLoggingURLProtocol.logger = nil
        try await super.tearDown()
    }

    /// Full Explore flow: login → contexts → topics → reset → createConversation(EXPLORE).
    func testExploreFlow() async throws {
        // === 1. LOGIN ===
        let deviceId = ProcessInfo.processInfo.environment["APERO_DEVICE_ID"] ?? "quanta"
        logger.note("STEP 1 — POST /auth/login deviceId=\(deviceId)")
        let login = try await client.auth.login(deviceId: deviceId)
        print("✅ login OK — user=\(login.user.displayName ?? login.user.id)")
        XCTAssertFalse(login.accessToken.isEmpty, "accessToken không được rỗng")

        // === 1b. ONBOARD nếu user chưa có targetLanguage ===
        // Explore yêu cầu user có `targetLanguageId` — onboarding sẽ set field này.
        if login.user.targetLanguageId == nil || login.user.onboardingCompletedAt == nil {
            logger.note("STEP 1b — user chưa onboard → POST /learning/onboarding")
            print("⚠️ user chưa có targetLanguage — chạy onboarding mặc định")
            _ = try await client.learning.onboarding(
                OnboardingRequest(
                    currentCEFR: .A1,
                    l1Language: "vi",
                    targetLanguage: "en",
                    userName: "Tester",
                    age: 25,
                    targetCEFR: .B1,
                    specificTarget: "I want to use English for business meetings.",
                    topics: ["business"],
                    deadlineWeeks: 12,
                    studyDaysPerWeek: 5,
                    lessonsPerWeek: 10
                )
            )
            print("✅ onboarding done")
        }

        // === 2. LIST CONTEXTS ===
        logger.note("STEP 2 — GET /explore/contexts")
        let contexts = try await client.explore.listContexts()
        XCTAssertFalse(contexts.isEmpty, "Server phải trả ít nhất 1 context")
        for ctx in contexts {
            print("   • \(ctx.slug) — \(ctx.name) (topics=\(ctx.topicCount), progress=\(ctx.progressPercent)%)")
        }
        let firstContext = try XCTUnwrap(contexts.first)
        print("✅ listContexts → \(contexts.count) contexts. Chọn: \(firstContext.name) (\(firstContext.id))")

        // === 3. LIST TOPICS (không truyền level — full list) ===
        logger.note("STEP 3a — GET /explore/contexts/\(firstContext.id)/topics (no level)")
        let allTopics = try await client.explore.listTopics(contextId: firstContext.id)
        print("✅ listTopics (no level) → \(allTopics.count) topics")
        XCTAssertFalse(allTopics.isEmpty, "Context phải có topic")

        // === 3b. LIST TOPICS với level=B1 ===
        logger.note("STEP 3b — GET /explore/contexts/\(firstContext.id)/topics?level=B1")
        let topicsB1 = try await client.explore.listTopics(
            contextId: firstContext.id, level: .B1
        )
        print("✅ listTopics (level=B1) → \(topicsB1.count) topics")

        // Pick scenario có lesson B1 để test tiếp
        let topicWithScenario = try XCTUnwrap(
            allTopics.first { !$0.scenarios.isEmpty },
            "Không có topic nào có scenario"
        )
        let scenario = try XCTUnwrap(topicWithScenario.scenarios.first)
        print("   chọn scenario: \(scenario.title) (state=\(scenario.state.rawValue), \(scenario.completedCount)/\(scenario.totalCount))")
        for al in scenario.availableLessons.prefix(3) {
            print("     - \(al.cefr.rawValue) lesson=\(al.lessonId) done=\(al.done) rec=\(al.recommended)")
        }
        let lesson = try XCTUnwrap(
            scenario.availableLessons.first(where: { $0.recommended })
                ?? scenario.availableLessons.first,
            "Scenario không có availableLessons"
        )

        // === 4. RESET SCENARIO ===
        // Có thể fail nếu đang có session chưa hoàn thành (ERR100) — coi như expected, log + tiếp.
        logger.note("STEP 4 — POST /explore/scenarios/\(scenario.id)/reset")
        do {
            let reset = try await client.explore.resetScenario(scenarioId: scenario.id)
            XCTAssertTrue(reset.success, "Reset trả success=false")
            print("✅ resetScenario OK")
        } catch let e as ApeError {
            if case .api(let status, let code, let msg, _) = e {
                print("⚠️ resetScenario \(status) \(code): \(msg ?? "nil") — skip (có thể đang có active session)")
            } else {
                throw e
            }
        }

        // === 5. CREATE EXPLORE CONVERSATION ===
        logger.note("STEP 5 — POST /conversations { lessonId, source: EXPLORE }")
        let conv = try await client.learning.createConversation(
            lessonId: lesson.lessonId,
            source: .explore
        )
        print("✅ conversation EXPLORE created: id=\(conv.id) lessonId=\(conv.lessonId ?? "?")")
        XCTAssertFalse(conv.id.isEmpty)

        print("✅ Explore flow done — xem chi tiết tại file log.")
    }
}
