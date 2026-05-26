import AperoServiceKitSwift
import XCTest

/// E2E test: login(deviceId="quanta") → current lesson → SSE session → quiz → score.
///
/// Khác với `HomeIntegrationTests`: KHÔNG auto-login trong `setUp` để file log
/// bắt được luôn request `/auth/login` đầu tiên.
///
/// Set `RUN_INTEGRATION=1` để chạy (gọi server thật). File log mặc định ghi vào
/// `<package_root>/apero-fullflow.log` (override qua env `APERO_FLOW_LOG_PATH`).
final class FullFlowLoggingTest: XCTestCase {

    private var client: ApeClient!
    private var logger: FlowLogger!

    override func setUp() async throws {
        try await super.setUp()
        try XCTSkipIf(
            ProcessInfo.processInfo.environment["RUN_INTEGRATION"] == nil,
            "Set RUN_INTEGRATION=1 để chạy test này (gọi server thật)"
        )

        // 1. Set up file logger
        let logPath = ProcessInfo.processInfo.environment["APERO_FLOW_LOG_PATH"]
            ?? FileManager.default.currentDirectoryPath + "/apero-fullflow.log"
        let logURL = URL(fileURLWithPath: logPath)
        self.logger = FlowLogger(fileURL: logURL)
        FlowLoggingURLProtocol.logger = self.logger
        print("📝 Flow log file: \(logURL.path)")

        // 2. Build URLSession config that goes through our logging protocol
        let cfg = URLSessionConfiguration.ephemeral
        cfg.protocolClasses = [FlowLoggingURLProtocol.self]
        cfg.timeoutIntervalForRequest = 300
        cfg.timeoutIntervalForResource = 600

        // 3. ApeClient (chưa login — sẽ login trong test method)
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

    /// Full flow: login → current lesson → conversation → SSE session → quiz → score.
    func testFullFlowFromLoginToScore() async throws {
        // === 1. LOGIN ===
        logger.note("STEP 1 — POST /auth/login deviceId=quanta")
        let login = try await client.auth.login(deviceId: "quanta")
        print("✅ login OK — user=\(login.user.displayName ?? login.user.id)")

        // === 2. FIND LESSON ĐANG HỌC ===
        // Ưu tiên `currentLesson` (nút Continue trên home). Nếu nil (onboarding chưa xong
        // hoặc server không expose), fallback sang AVAILABLE lesson đầu trong list.
        logger.note("STEP 2 — tìm lesson đang học (currentLesson → fallback listLessons)")
        var lesson: Lesson? = try await client.learning.currentLesson()
        if lesson == nil {
            print("⚠️ currentLesson nil — fallback sang listLessons")
            let page = try await client.learning.listLessons()
            lesson = page.data.first { $0.status == .available } ?? page.data.first
        }
        let target = try XCTUnwrap(lesson, "Không có lesson nào để học")
        print("✅ lesson đang học: \(target.lessonRef) (id=\(target.id), status=\(target.status.rawValue))")

        // === 3. TẠO CONVERSATION ===
        logger.note("STEP 3 — POST /conversations lessonId=\(target.lessonRef)")
        let conv = try await client.learning.createConversation(lessonId: target.id)
        print("✅ conversation: \(conv.id)")

        // === 4. STREAM SESSION cho đến khi isFinished ===
        logger.note("STEP 4 — POST /learning/session/\(conv.id) (SSE) — loop tới khi isFinished")
        let selectedQuizIds = try await runSessionUntilFinished(conversationId: conv.id)
        print("✅ session finished — \(selectedQuizIds.count) quiz(zes) selected")

        // === 5. QUIZ PHASE ===
        logger.note("STEP 5 — GET quizList + quizDetail + POST quizEval loop")
        let quizzes = try await client.learning.quizList(conversationId: conv.id)
        XCTAssertEqual(quizzes.count, selectedQuizIds.count,
                       "quizList count phải khớp selectedQuizIds")
        print("✅ quizList → \(quizzes.count) quizzes")

        var submitted = 0
        var skipped = 0
        for (idx, q) in quizzes.enumerated() {
            do {
                let detail = try await client.learning.quizDetail(
                    conversationId: conv.id, quizId: q.id
                )
                let answer = makeUserAnswer(for: detail)
                print("[\(idx + 1)/\(quizzes.count)] quizId=\(detail.id) type=\(detail.type.rawValue) → \(describeAnswer(answer))")
                let resp = try await client.learning.quizEval(
                    conversationId: conv.id,
                    request: QuizEvalRequest(quizId: detail.id, userAnswer: answer)
                )
                submitted += 1
                print("   → score=\(resp.score) progress=\(resp.quizCompleted)/\(resp.quizTotal) allCompleted=\(resp.allQuizCompleted)")
            } catch ApeError.api(409, "ERR111", _, _) {
                skipped += 1
                print("[\(idx + 1)/\(quizzes.count)] skipped (ERR111 — already answered)")
            }
        }
        print("✅ quiz phase done — submitted=\(submitted) skipped=\(skipped)")

        // === 6. SCORE LESSON ===
        // Lưu ý: dev server có thể trả 502 ERR19 do bug AI Core (xem comment trong Home.swift).
        logger.note("STEP 6 — POST /session/\(conv.id)/score")
        do {
            let score = try await client.learning.scoreLesson(conversationId: conv.id)
            let s = score.lessonScore
            print("""
                ✅ scoreLesson SUCCESS
                   LScore:   \(s.scores.lScore)
                   D1..D6:   \(s.dims.d1.score) / \(s.dims.d2.score) / \(s.dims.d3.score) / \(s.dims.d4.score) / \(s.dims.d5.score) / \(s.dims.d6.score)
                   vocab:    \(s.count.vocabCompleted)/\(s.count.vocabTotal)
                   phrase:   \(s.count.phraseCompleted)/\(s.count.phraseTotal)
                   mission:  \(s.count.missionCompleted)/\(s.count.missionTotal)
                   toptip:   \(s.toptip ?? "nil")
                   next:     \(score.nextLesson?.lessonId ?? "nil")
                """)
            XCTAssertGreaterThanOrEqual(s.scores.lScore, 0, "LScore phải >= 0")
        } catch let e as ApeError {
            if case .api(let status, let code, let msg, _) = e, status == 502, code == "ERR19" {
                logger.note("scoreLesson trả 502 ERR19 — known backend bug, SKIP")
                print("⚠️ scoreLesson 502 ERR19 (backend bug) — message: \(msg ?? "nil")")
                throw XCTSkip("Backend bug ERR19 — đã capture đầy đủ trong log file.")
            }
            throw e
        }

        // === 7. Verify lesson kế đã unlock ===
        logger.note("STEP 7 — GET /learning/lessons (verify lesson kế unlock)")
        _ = try await client.learning.listLessons()
        print("✅ done — xem chi tiết tại file log.")
    }

    // MARK: - Helpers

    private func runSessionUntilFinished(
        conversationId: String,
        maxTurns: Int = 30
    ) async throws -> [String] {
        var turnIdx = 0
        var lastHint: String?
        var quizIds: [String] = []

        while turnIdx < maxTurns {
            let turn: SessionTurnRequest = turnIdx == 0
                ? SessionTurnRequest()
                : SessionTurnRequest(message: lastHint)
            logger.note("SSE turn #\(turnIdx) — message: \(turn.message ?? "(opening)")")

            var thisTurnFinished = false
            var thisTurnHint: String?
            var thisTurnQuizIds: [String] = []

            for try await event in client.learning.streamSession(
                conversationId: conversationId, turn: turn
            ) {
                switch event {
                case .lessonTurn(let p):
                    thisTurnHint = p.hint
                    thisTurnQuizIds = p.selectedQuizIds
                    if p.flags.isFinished { thisTurnFinished = true }
                case .streamEnd(_, _, let isFinished, let ids, _):
                    if isFinished { thisTurnFinished = true }
                    if !ids.isEmpty { thisTurnQuizIds = ids }
                case .error(let msg):
                    XCTFail("SSE error: \(msg)")
                    return []
                default:
                    break
                }
            }

            print("  turn #\(turnIdx) hint=\"\(thisTurnHint ?? "")\" finished=\(thisTurnFinished)")
            if thisTurnFinished {
                quizIds = thisTurnQuizIds
                break
            }
            lastHint = thisTurnHint ?? "I see, please continue."
            turnIdx += 1
        }
        return quizIds
    }

    private func makeUserAnswer(for q: Question) -> UserAnswer {
        switch q.payload {
        case .mcq(_, let correctIndex):
            return .index(correctIndex)
        case .readAloud(let promptDisplay):
            return .text(promptDisplay)
        case .sentenceBuild(let words, let examples):
            return .text(examples.first ?? words.joined(separator: " "))
        case .unknown:
            return .text("")
        }
    }

    private func describeAnswer(_ a: UserAnswer) -> String {
        switch a {
        case .index(let i): return "index=\(i)"
        case .text(let s):  return "text=\"\(s)\""
        }
    }
}
