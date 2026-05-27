//
//  ExploreContext.swift
//  IIP505
//
//  Domain entities for the Explore flow (API §11).
//

import Foundation

public nonisolated struct ExploreContext: Identifiable, Sendable, Hashable {
    public let id: String
    public let slug: String
    public let name: String
    public let order: Int
    public let thumbnailUrl: String?
    public let topicCount: Int
    public let progressPercent: Int

    public init(
        id: String,
        slug: String,
        name: String,
        order: Int,
        thumbnailUrl: String?,
        topicCount: Int,
        progressPercent: Int
    ) {
        self.id = id
        self.slug = slug
        self.name = name
        self.order = order
        self.thumbnailUrl = thumbnailUrl
        self.topicCount = topicCount
        self.progressPercent = progressPercent
    }
}

public nonisolated struct ExploreTopic: Identifiable, Sendable, Hashable {
    public let id: String
    public let slug: String
    public let name: String
    public let order: Int
    public let progressPercent: Int
    public let scenarios: [ExploreScenario]

    public init(
        id: String,
        slug: String,
        name: String,
        order: Int,
        progressPercent: Int,
        scenarios: [ExploreScenario]
    ) {
        self.id = id
        self.slug = slug
        self.name = name
        self.order = order
        self.progressPercent = progressPercent
        self.scenarios = scenarios
    }
}

public nonisolated struct ExploreScenario: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let description: String?
    public let backgroundImg: String?
    public let completedCount: Int
    public let totalCount: Int
    public let progressPercent: Int
    public let state: ExploreScenarioState
    public let availableLessons: [ExploreAvailableLesson]

    public init(
        id: String,
        title: String,
        description: String?,
        backgroundImg: String?,
        completedCount: Int,
        totalCount: Int,
        progressPercent: Int,
        state: ExploreScenarioState,
        availableLessons: [ExploreAvailableLesson]
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.backgroundImg = backgroundImg
        self.completedCount = completedCount
        self.totalCount = totalCount
        self.progressPercent = progressPercent
        self.state = state
        self.availableLessons = availableLessons
    }
}

public nonisolated struct ExploreAvailableLesson: Identifiable, Sendable, Hashable {
    public var id: String { lessonId }
    public let lessonId: String
    public let cefr: CEFRLevel
    public let cefrOrder: Int
    public let done: Bool
    public let recommended: Bool

    public init(
        lessonId: String,
        cefr: CEFRLevel,
        cefrOrder: Int,
        done: Bool,
        recommended: Bool
    ) {
        self.lessonId = lessonId
        self.cefr = cefr
        self.cefrOrder = cefrOrder
        self.done = done
        self.recommended = recommended
    }
}

public nonisolated enum ExploreScenarioState: String, Sendable, Hashable {
    case start
    case resume
    case startOver
}
