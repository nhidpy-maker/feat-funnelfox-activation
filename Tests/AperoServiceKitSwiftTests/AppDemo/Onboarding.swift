import AperoServiceKitSwift
import XCTest

/// Integration test cho `POST /learning/onboarding` — gọi server dev thật.
///
/// Chạy: `RUN_INTEGRATION=1 swift test --filter OnboardingIntegrationTests`.
/// Mặc định skip để CI không phụ thuộc môi trường mạng.
final class OnboardingIntegrationTests: XCTestCase {

    private var client: ApeClient!

    override func setUp() async throws {
        try await super.setUp()
        let config = ApeConfig(
            baseURL: URL(
                string: "https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1/"
            )!,
            tokenRefresher: { [weak self] refreshToken in
                try await self?.refreshTokens(refreshToken: refreshToken) ?? (
                    accessToken: "mock-access",
                    refreshToken: "mock-refresh"
                )
            }
        )
        client = ApeClient(config: config)

        // Login trước để lấy access token; SDK tự lưu vào tokenStore.
        let resp = try await client.auth.login(deviceId: "device-002")
        print("Logged in: \(resp.user.displayName ?? resp.user.id)")
    }

    // MARK: - Body mẫu (theo docs MOBILE_API_INTEGRATION_v2.md §5.1)

    /// Build request body với đầy đủ field theo example trong docs API v2.
    ///
    /// API v2 thêm `targetLanguage` là field **required** — example trong docs có
    /// `l1_language: "vi"` nên target language là `"en"` (user muốn học tiếng Anh
    /// cho business meetings).
    private func makeRequestBody() -> OnboardingRequest {
        OnboardingRequest(
            currentCEFR: .A1,
            l1Language: "vi",
            targetLanguage: "en",
            userName: "Minh",
            age: 25,
            targetCEFR: .B1,
            specificTarget: "I want to be able to have business meetings in English.",
            topics: ["business", "travel"],
            deadlineWeeks: 12,
            studyDaysPerWeek: 5,
            lessonsPerWeek: 10,
            persona: "friendly",
            accent: "american",
            feedbackStyle: "encouraging"
        )
    }

    // MARK: - Test 1: Encode body khớp với example trong docs

    /// Đảm bảo SDK serialize body request đúng schema `snake_case` mà server expect.
    /// Test này không gọi network — chạy ở CI bình thường, không cần `RUN_INTEGRATION`.
    func testOnboardingBodyMatchesDocsExample() throws {
        let req = makeRequestBody()
        let data = try JSONEncoder().encode(req)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(json["user_name"] as? String, "Minh")
        XCTAssertEqual(json["age"] as? Int, 25)
        XCTAssertEqual(json["current_cefr"] as? String, "A1")
        XCTAssertEqual(json["target_cefr"] as? String, "B1")
        XCTAssertEqual(
            json["specific_target"] as? String,
            "I want to be able to have business meetings in English."
        )
        XCTAssertEqual(json["topics"] as? [String], ["business", "travel"])
        XCTAssertEqual(json["deadline_weeks"] as? Int, 12)
        XCTAssertEqual(json["study_days_per_week"] as? Int, 5)
        XCTAssertEqual(json["lessons_per_week"] as? Int, 10)
        XCTAssertEqual(json["persona"] as? String, "friendly")
        XCTAssertEqual(json["accent"] as? String, "american")
        XCTAssertEqual(json["feedback_style"] as? String, "encouraging")
        XCTAssertEqual(json["l1_language"] as? String, "vi")
        XCTAssertEqual(json["targetLanguage"] as? String, "en")
    }

    // MARK: - Test 2: Gọi server thật và log full learning path

    func testOnboardingOnDevServer() async throws {
        try XCTSkipIf(
            ProcessInfo.processInfo.environment["RUN_INTEGRATION"] == nil,
            "Set RUN_INTEGRATION=1 để chạy test này (gọi server thật)"
        )

        let req = makeRequestBody()
        let path = try await client.learning.onboarding(req)

        // === User profile resolved ===
        print("=== Onboarding User Profile ===")
        print("Name: \(path.user.name ?? "nil")")
        print("Current CEFR: \(path.user.currentCefr)")
        print("Target CEFR: \(path.user.targetCefr ?? "nil")")
        print("Goal: \(path.user.goal ?? "nil")")
        print("Deadline: \(path.user.deadline ?? "nil")")
        print("Deadline Weeks: \(path.user.deadlineWeeks?.description ?? "nil")")
        print("L1 Language: \(path.user.l1Language)")
        print("Target Language: \(path.user.targetLanguage)")
        print("Study Days/Week: \(path.user.studyDaysPerWeek?.description ?? "nil")")
        print("lwRequired: \(path.user.lwRequired)")

        // === Learning path overview ===
        print("\n=== Learning Path ===")
        print("Total lessons to target: \(path.totalLessonsToTarget)")
        print("Total lessons journey: \(path.totalLessonsJourney)")
        print("Lessons per day: \(path.lessonsPerDay)")
        print("Pace: \(path.pace)")
        print("Selected contexts: \(path.selectedContexts.joined(separator: ", "))")
        print("Level distribution: \(path.levelDistribution)")

        // === Lessons (overview) ===
        print("\n=== Lessons Overview (\(path.lessons.count)) ===")
        for lesson in path.lessons.prefix(10) {
            print("""
                #\(lesson.order) [\(lesson.level)] \(lesson.lessonRef)
                  Phase: \(lesson.phase ?? "nil")
                  Context: \(lesson.context ?? "nil") / Topic: \(lesson.topic ?? "nil")
                  Scenario: \(lesson.scenarioTitle ?? "nil")
                """)
        }
        if path.lessons.count > 10 {
            print("  ... and \(path.lessons.count - 10) more")
        }

        // === Checkpoints ===
        print("\n=== Checkpoints (\(path.checkpoints.count)) ===")
        for cp in path.checkpoints {
            print("  @lesson \(cp.atLesson) [\(cp.type)]: \(cp.message)")
        }

        // === First 3 lessons detail ===
        print("\n=== First 3 Lessons Detail ===")
        for detail in path.first3Details {
            print("""

                --- Lesson #\(detail.order) (\(detail.lessonRef)) ---
                Level: \(detail.level)
                Scenario: \(detail.scenarioTitle ?? "nil")
                Description: \(detail.scenarioDescription ?? "nil")
                Time talk/quiz: \(detail.timeTalk?.description ?? "nil") / \(detail.timeQuiz?.description ?? "nil") sec
                Context/Topic: \(detail.contextName ?? "nil") / \(detail.topicName ?? "nil")
                Intro: \(detail.introLesson ?? "nil")
                """)

            print("  Missions:")
            for m in detail.missions {
                print("    [\(m.order)] \(m.missionRef): \(m.title)")
            }
            print("  Vocabularies (\(detail.vocabularies.count)):")
            for v in detail.vocabularies.prefix(5) {
                print("    \(v.vocabRef): \(v.vocabularyDisplay) [\(v.wordType ?? "?")] — \(v.definitionNative ?? v.definitionTarget ?? "")")
            }
            print("  Phrases (\(detail.phrases.count)):")
            for p in detail.phrases.prefix(5) {
                print("    \(p.phraseRef): \(p.text) — \(p.meaningNative ?? p.meaningTarget ?? "")")
            }
        }

        // === Assertions ===
        XCTAssertEqual(path.user.l1Language, "vi", "l1Language phải match input")
        XCTAssertEqual(path.user.targetLanguage, "en", "targetLanguage phải match input")
        XCTAssertGreaterThan(path.totalLessonsToTarget, 0, "Phải có ít nhất 1 lesson")
        XCTAssertEqual(path.lessons.count, path.totalLessonsToTarget, "lessons.count khớp totalLessonsToTarget")
        XCTAssertFalse(path.first3Details.isEmpty, "Phải có first3Details")
        XCTAssertEqual(path.first3Details.count, min(3, path.lessons.count))
    }

    // MARK: - Helpers

    private func refreshTokens(refreshToken: String) async throws -> RefreshedTokens {
        try await Task.sleep(nanoseconds: 500_000_000)
        return (accessToken: "new-access-token", refreshToken: "new-refresh-token")
    }
}
