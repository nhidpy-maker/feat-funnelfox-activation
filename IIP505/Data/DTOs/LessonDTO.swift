//
//  LessonDTO.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

import Foundation

nonisolated struct LessonMissionDTO: Decodable, Sendable {
    let id: String
    let title: String
    let intro: String?

    func toDomain() -> LessonMission {
        LessonMission(id: id, title: title, intro: intro)
    }
}

nonisolated struct LessonScenarioDTO: Decodable, Sendable {
    let id: String
    let title: String
    let description: String?

    func toDomain() -> LessonScenario {
        LessonScenario(id: id, title: title, description: description)
    }
}

nonisolated struct LessonContextDTO: Decodable, Sendable {
    let id: String
    let name: String

    func toDomain() -> LessonContext {
        LessonContext(id: id, name: name)
    }
}

nonisolated struct LessonTopicDTO: Decodable, Sendable {
    let id: String
    let name: String

    func toDomain() -> LessonTopic {
        LessonTopic(id: id, name: name)
    }
}

nonisolated struct LessonScoreDTO: Decodable, Sendable {
    let overallScore: Int
    let d1Pronunciation: Int
    let d2Fluency: Int
    let d3Grammar: Int
    let d4Vocabulary: Int
    let d5Task: Int
    let d6Register: Int
    let topTip: String

    func toDomain() -> LessonScore {
        LessonScore(
            overallScore: overallScore,
            d1Pronunciation: d1Pronunciation,
            d2Fluency: d2Fluency,
            d3Grammar: d3Grammar,
            d4Vocabulary: d4Vocabulary,
            d5Task: d5Task,
            d6Register: d6Register,
            topTip: topTip
        )
    }
}

nonisolated struct LessonDTO: Decodable, Sendable {
    let id: String
    let lessonRef: String
    let missions: [LessonMissionDTO]
    let status: String
    let unlockedAt: String?
    let completedAt: String?
    let lastScore: LessonScoreDTO?
    let scenario: LessonScenarioDTO
    let context: LessonContextDTO
    let topic: LessonTopicDTO

    func toDomain() -> Lesson {
        Lesson(
            id: id,
            lessonRef: lessonRef,
            missions: missions.map { $0.toDomain() },
            status: LessonStatus(rawValue: status) ?? .locked,
            unlockedAt: unlockedAt.flatMap { ISO8601DateFormatter().date(from: $0) },
            completedAt: completedAt.flatMap { ISO8601DateFormatter().date(from: $0) },
            lastScore: lastScore?.toDomain(),
            scenario: scenario.toDomain(),
            context: context.toDomain(),
            topic: topic.toDomain()
        )
    }
}

nonisolated struct LessonListResponseDTO: Decodable, Sendable {
    let data: [LessonDTO]
}
