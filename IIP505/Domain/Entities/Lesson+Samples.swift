//
//  Lesson+Samples.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

import Foundation

extension Lesson {
    static let previewSamples: [Lesson] = [
        Lesson(
            id: "lesson-001",
            lessonRef: "lesson.001",
            missions: [
                LessonMission(id: "mission-001", title: "Introduce yourself and describe your experience", intro: nil, order: 1),
                LessonMission(id: "mission-002", title: "Discuss your strengths", intro: nil, order: 2)
            ],
            status: .completed,
            unlockedAt: Date(timeIntervalSinceNow: -86400 * 10),
            completedAt: Date(timeIntervalSinceNow: -86400 * 4),
            lastScore: LessonScore(
                overallScore: 82,
                d1Pronunciation: 85,
                d2Fluency: 78,
                d3Grammar: 90,
                d4Vocabulary: 80,
                d5Task: 75,
                d6Register: 88,
                topTip: "Try reading English texts aloud for 5 minutes each day."
            ),
            scenario: LessonScenario(
                id: "scn-001",
                title: "Tech company HR phone screen",
                description: "Today you are going to attend a job interview at a local company.",
                backgroundImageUrl: nil
            ),
            context: LessonContext(id: "ctx-001", name: "Job Interview"),
            topic: LessonTopic(id: "topic-001", name: "Tech Industry")
        ),

        Lesson(
            id: "lesson-002",
            lessonRef: "lesson.002",
            missions: [
                LessonMission(id: "mission-003", title: "Negotiate your salary confidently", intro: nil, order: 1)
            ],
            status: .available,
            unlockedAt: Date(timeIntervalSinceNow: -86400 * 4),
            completedAt: nil,
            lastScore: nil,
            scenario: LessonScenario(
                id: "scn-002",
                title: "Salary Negotiation",
                description: "You are discussing compensation with a hiring manager.",
                backgroundImageUrl: nil
            ),
            context: LessonContext(id: "ctx-001", name: "Job Interview"),
            topic: LessonTopic(id: "topic-001", name: "Tech Industry")
        ),

        Lesson(
            id: "lesson-003",
            lessonRef: "lesson.003",
            missions: [
                LessonMission(id: "mission-004", title: "Make small talk with a colleague", intro: nil, order: 1)
            ],
            status: .locked,
            unlockedAt: nil,
            completedAt: nil,
            lastScore: nil,
            scenario: LessonScenario(
                id: "scn-003",
                title: "Office Small Talk",
                description: "You meet a new colleague at the coffee machine.",
                backgroundImageUrl: nil
            ),
            context: LessonContext(id: "ctx-002", name: "Workplace"),
            topic: LessonTopic(id: "topic-002", name: "Daily Conversation")
        ),

        Lesson(
            id: "lesson-004",
            lessonRef: "lesson.004",
            missions: [
                LessonMission(id: "mission-005", title: "Present your project update", intro: nil, order: 1),
                LessonMission(id: "mission-006", title: "Handle questions from the team", intro: nil, order: 2)
            ],
            status: .locked,
            unlockedAt: nil,
            completedAt: nil,
            lastScore: nil,
            scenario: LessonScenario(
                id: "scn-004",
                title: "Team Status Meeting",
                description: "You are presenting a weekly update to your team.",
                backgroundImageUrl: nil
            ),
            context: LessonContext(id: "ctx-002", name: "Workplace"),
            topic: LessonTopic(id: "topic-003", name: "Meetings & Presentations")
        ),

        Lesson(
            id: "lesson-005",
            lessonRef: "lesson.005",
            missions: [
                LessonMission(id: "mission-007", title: "Check in and describe your room", intro: nil, order: 1)
            ],
            status: .locked,
            unlockedAt: nil,
            completedAt: nil,
            lastScore: nil,
            scenario: LessonScenario(
                id: "scn-005",
                title: "Hotel Check-In",
                description: "You arrive at your hotel after a long flight.",
                backgroundImageUrl: nil
            ),
            context: LessonContext(id: "ctx-003", name: "Travel"),
            topic: LessonTopic(id: "topic-004", name: "Hotel & Accommodation")
        )
    ]
}
