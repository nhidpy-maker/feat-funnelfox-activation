//
//  LessonRemoteDataSource.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

import Foundation

protocol LessonRemoteDataSource: Sendable {
    func fetchLessons() async throws -> [LessonDTO]
}

// MARK: - Fake implementation

// Fake data source giả lập network — trả dữ liệu cứng kèm độ trễ giả lập.
// Khi có API thật, chỉ cần thay impl này bằng implementation gọi APIClient
// trong DI container; ViewModel/Repository không cần đổi.
nonisolated struct FakeLessonRemoteDataSource: LessonRemoteDataSource {

    private static let fakeJSON: String = """
    {
      "data": [
        {
          "id": "lesson-001",
          "lessonRef": "lesson.001",
          "missions": [
            { "id": "mission-001", "title": "Introduce yourself and describe your experience", "intro": null },
            { "id": "mission-002", "title": "Discuss your strengths", "intro": null }
          ],
          "status": "COMPLETED",
          "unlockedAt": "2026-05-09T00:00:00.000Z",
          "completedAt": "2026-05-15T08:30:00.000Z",
          "lastScore": {
            "overallScore": 82,
            "d1Pronunciation": 85,
            "d2Fluency": 78,
            "d3Grammar": 90,
            "d4Vocabulary": 80,
            "d5Task": 75,
            "d6Register": 88,
            "topTip": "Try reading English texts aloud for 5 minutes each day."
          },
          "scenario": {
            "id": "scn-001",
            "title": "Tech company HR phone screen",
            "description": "Today you are going to attend a job interview at a local company."
          },
          "context": { "id": "ctx-001", "name": "Job Interview" },
          "topic": { "id": "topic-001", "name": "Tech Industry" }
        },
        {
          "id": "lesson-002",
          "lessonRef": "lesson.002",
          "missions": [
            { "id": "mission-003", "title": "Negotiate your salary confidently", "intro": null }
          ],
          "status": "AVAILABLE",
          "unlockedAt": "2026-05-15T00:00:00.000Z",
          "completedAt": null,
          "lastScore": null,
          "scenario": {
            "id": "scn-002",
            "title": "Salary Negotiation",
            "description": "You are discussing compensation with a hiring manager."
          },
          "context": { "id": "ctx-001", "name": "Job Interview" },
          "topic": { "id": "topic-001", "name": "Tech Industry" }
        },
        {
          "id": "lesson-003",
          "lessonRef": "lesson.003",
          "missions": [
            { "id": "mission-004", "title": "Make small talk with a colleague", "intro": null }
          ],
          "status": "LOCKED",
          "unlockedAt": null,
          "completedAt": null,
          "lastScore": null,
          "scenario": {
            "id": "scn-003",
            "title": "Office Small Talk",
            "description": "You meet a new colleague at the coffee machine."
          },
          "context": { "id": "ctx-002", "name": "Workplace" },
          "topic": { "id": "topic-002", "name": "Daily Conversation" }
        },
        {
          "id": "lesson-004",
          "lessonRef": "lesson.004",
          "missions": [
            { "id": "mission-005", "title": "Present your project update", "intro": null },
            { "id": "mission-006", "title": "Handle questions from the team", "intro": null }
          ],
          "status": "LOCKED",
          "unlockedAt": null,
          "completedAt": null,
          "lastScore": null,
          "scenario": {
            "id": "scn-004",
            "title": "Team Status Meeting",
            "description": "You are presenting a weekly update to your team."
          },
          "context": { "id": "ctx-002", "name": "Workplace" },
          "topic": { "id": "topic-003", "name": "Meetings & Presentations" }
        },
        {
          "id": "lesson-005",
          "lessonRef": "lesson.005",
          "missions": [
            { "id": "mission-007", "title": "Check in and describe your room", "intro": null }
          ],
          "status": "LOCKED",
          "unlockedAt": null,
          "completedAt": null,
          "lastScore": null,
          "scenario": {
            "id": "scn-005",
            "title": "Hotel Check-In",
            "description": "You arrive at your hotel after a long flight."
          },
          "context": { "id": "ctx-003", "name": "Travel" },
          "topic": { "id": "topic-004", "name": "Hotel & Accommodation" }
        }
      ]
    }
    """

    private let simulatedDelay: UInt64

    init(simulatedDelayNanoseconds: UInt64 = 600_000_000) {
        self.simulatedDelay = simulatedDelayNanoseconds
    }

    func fetchLessons() async throws -> [LessonDTO] {
        if simulatedDelay > 0 {
            try await Task.sleep(nanoseconds: simulatedDelay)
        }

        guard let data = Self.fakeJSON.data(using: .utf8) else {
            throw NetworkError.invalidResponse
        }

        do {
            let response = try JSONDecoder().decode(LessonListResponseDTO.self, from: data)
            return response.data
        } catch {
            throw NetworkError.decoding(error)
        }
    }
}
