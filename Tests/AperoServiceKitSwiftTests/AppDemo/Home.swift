import AperoServiceKitSwift
import XCTest

final class HomeIntegrationTests: XCTestCase {
    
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
        
        // Login trước để lấy token, tự động lưu vào tokenStore
        let resp = try await client.auth.login(deviceId: "device-12345")
        print("Logged in: \(resp.user.displayName ?? resp.user.id)")
    }

    func testLoginOnDevServer() async throws {
        try XCTSkipIf(
            ProcessInfo.processInfo.environment["RUN_INTEGRATION"] == nil,
            "Set RUN_INTEGRATION=1 để chạy test này (gọi server thật)"
        )

        let resp = try await client.auth.login(deviceId: "device-12345")
        
        print("=== User Info ===")
        print("ID: \(resp.user.id)")
        print("Device ID: \(resp.user.deviceId)")
        print("Display Name: \(resp.user.displayName ?? "nil")")
        print("Native Locale: \(resp.user.nativeLocale ?? "nil")")
        print("Target Language ID: \(resp.user.targetLanguageId ?? "nil")")
        print("Current Level ID: \(resp.user.currentLevelId ?? "nil")")
        print("Onboarding Completed At: \(resp.user.onboardingCompletedAt ?? "nil")")
        print("Is Active: \(resp.user.isActive)")
        print("Created At: \(resp.user.createdAt)")
        print("Access Token: \(resp.accessToken)")
        print("Refresh Token: \(resp.refreshToken)")
        
        XCTAssertFalse(resp.accessToken.isEmpty)
    }
    
    func testFetchLesson() async throws {
        try XCTSkipIf(
            ProcessInfo.processInfo.environment["RUN_INTEGRATION"] == nil,
            "Set RUN_INTEGRATION=1 để chạy test này (gọi server thật)"
        )
        
        // Token đã được inject tự động từ tokenStore sau login ở setUp()
        let lessons = try await client.learning.listLessons()
        
        print("=== Lessons ===")
        for lesson in lessons {
            print("""
                ID: \(lesson.id)
                Ref: \(lesson.lessonRef)
                Status: \(lesson.status.rawValue)
                Scenario: \(lesson.scenario.title) (\(lesson.scenario.id))
                Context: \(lesson.context.name) (\(lesson.context.id))
                Topic: \(lesson.topic.name) (\(lesson.topic.id))
                Missions: \(lesson.missions.map { "\($0.title)(\($0.id))" }.joined(separator: ", "))
                Unlocked At: \(lesson.unlockedAt ?? "nil")
                Completed At: \(lesson.completedAt ?? "nil")
                """)
            if let score = lesson.lastScore {
                print("""
                    Last Score:
                      Overall: \(score.overallScore)
                      Pronunciation: \(score.d1Pronunciation)
                      Fluency: \(score.d2Fluency)
                      Grammar: \(score.d3Grammar)
                      Vocabulary: \(score.d4Vocabulary)
                      Task: \(score.d5Task)
                      Register: \(score.d6Register)
                      Top Tip: \(score.topTip ?? "nil")
                    """)
            }
        }
        XCTAssertFalse(lessons.isEmpty)
    }

    private func refreshTokens(refreshToken: String) async throws -> RefreshedTokens {
        try await Task.sleep(nanoseconds: 500_000_000)
        return (accessToken: "new-access-token", refreshToken: "new-refresh-token")
    }
}
