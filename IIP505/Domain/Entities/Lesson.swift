//
//  Lesson.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

import Foundation

public nonisolated struct Lesson: Identifiable, Sendable, Hashable {
    public let id: String
    public let lessonRef: String
    public let missions: [LessonMission]
    public let status: LessonStatus
    public let unlockedAt: Date?
    public let completedAt: Date?
    public let lastScore: LessonScore?
    public let scenario: LessonScenario
    public let context: LessonContext
    public let topic: LessonTopic
    public let checkpoint: LessonCheckpoint?

    public init(
        id: String,
        lessonRef: String,
        missions: [LessonMission],
        status: LessonStatus,
        unlockedAt: Date?,
        completedAt: Date?,
        lastScore: LessonScore?,
        scenario: LessonScenario,
        context: LessonContext,
        topic: LessonTopic,
        checkpoint: LessonCheckpoint? = nil
    ) {
        self.id = id
        self.lessonRef = lessonRef
        self.missions = missions
        self.status = status
        self.unlockedAt = unlockedAt
        self.completedAt = completedAt
        self.lastScore = lastScore
        self.scenario = scenario
        self.context = context
        self.topic = topic
        self.checkpoint = checkpoint
    }
}

public enum LessonStatus: String, Sendable, Hashable {
    case available = "AVAILABLE"
    case locked = "LOCKED"
    case completed = "COMPLETED"
    case upcoming = "UPCOMING"
}

public enum LessonCheckpointType: String, Sendable, Hashable {
    case quality
    case perDim
    case pathProgress
}

public nonisolated struct LessonCheckpoint: Sendable, Hashable {
    public let type: LessonCheckpointType
    public let message: String
    /// Số thứ tự cột mốc → hiển "CHECKPOINT 0X" trên overlay ăn mừng (Home v2). `nil` nếu BE chưa gửi.
    public let no: Int?
    /// Cờ "mới đạt" do engine learning-path (BE) set đúng 1 lần. Client đọc để bật
    /// overlay ăn mừng, KHÔNG tự dedup / mark-seen. Mặc định `false`.
    public let justAchieved: Bool

    public init(type: LessonCheckpointType, message: String, no: Int? = nil, justAchieved: Bool = false) {
        self.type = type
        self.message = message
        self.no = no
        self.justAchieved = justAchieved
    }
}

public nonisolated struct LessonMission: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let intro: String?
    public let introAudioUrl: String?
    public let order: Int

    public init(id: String, title: String, intro: String?, introAudioUrl: String? = nil, order: Int) {
        self.id = id
        self.title = title
        self.intro = intro
        self.introAudioUrl = introAudioUrl
        self.order = order
    }
}

public nonisolated struct LessonScenario: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let description: String?
    public let backgroundImageUrl: String?

    public init(id: String, title: String, description: String?, backgroundImageUrl: String? = nil) {
        self.id = id
        self.title = title
        self.description = description
        self.backgroundImageUrl = backgroundImageUrl
    }
}

public nonisolated struct LessonContext: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

public nonisolated struct LessonTopic: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

public nonisolated struct LessonScore: Sendable, Hashable {
    public let overallScore: Int
    public let d1Pronunciation: Int
    public let d2Fluency: Int
    public let d3Grammar: Int
    public let d4Vocabulary: Int
    public let d5Task: Int
    public let d6Register: Int
    public let topTip: String?

    public init(
        overallScore: Int,
        d1Pronunciation: Int,
        d2Fluency: Int,
        d3Grammar: Int,
        d4Vocabulary: Int,
        d5Task: Int,
        d6Register: Int,
        topTip: String?
    ) {
        self.overallScore = overallScore
        self.d1Pronunciation = d1Pronunciation
        self.d2Fluency = d2Fluency
        self.d3Grammar = d3Grammar
        self.d4Vocabulary = d4Vocabulary
        self.d5Task = d5Task
        self.d6Register = d6Register
        self.topTip = topTip
    }
}
