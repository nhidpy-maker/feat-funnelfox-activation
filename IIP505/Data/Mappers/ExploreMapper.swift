//
//  ExploreMapper.swift
//  IIP505
//

import AperoServiceKitSwift

nonisolated enum ExploreMapper {
    static func toDomain(_ dto: AperoServiceKitSwift.ExploreContext) -> ExploreContext {
        ExploreContext(
            id: dto.id,
            slug: dto.slug,
            name: dto.name,
            order: dto.order,
            thumbnailUrl: dto.thumbnailUrl,
            topicCount: dto.topicCount,
            progressPercent: dto.progressPercent
        )
    }

    static func toDomain(_ dto: AperoServiceKitSwift.ExploreTopic) -> ExploreTopic {
        ExploreTopic(
            id: dto.id,
            slug: dto.slug,
            name: dto.name,
            order: dto.order,
            progressPercent: dto.progressPercent,
            scenarios: dto.scenarios.map(toDomain)
        )
    }

    static func toDomain(_ dto: AperoServiceKitSwift.ExploreScenario) -> ExploreScenario {
        ExploreScenario(
            id: dto.id,
            title: dto.title,
            description: dto.description,
            backgroundImg: dto.backgroundImg,
            completedCount: dto.completedCount,
            totalCount: dto.totalCount,
            progressPercent: dto.progressPercent,
            state: stateToDomain(dto.state),
            availableLessons: dto.availableLessons.map(toDomain)
        )
    }

    static func toDomain(_ dto: AperoServiceKitSwift.ExploreAvailableLesson) -> ExploreAvailableLesson {
        ExploreAvailableLesson(
            lessonId: dto.lessonId,
            cefr: CEFRLevel(rawValue: dto.cefr.rawValue) ?? .a1,
            cefrOrder: dto.cefrOrder,
            done: dto.done,
            recommended: dto.recommended
        )
    }

    private static func stateToDomain(_ dto: AperoServiceKitSwift.ExploreScenarioState) -> ExploreScenarioState {
        switch dto {
        case .start:     return .start
        case .resume:    return .resume
        case .startOver: return .startOver
        }
    }
}
