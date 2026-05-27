//
//  LessonMapper.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated enum LessonMapper {
    static func toDomain(_ dto: AperoServiceKitSwift.Lesson) -> Lesson {
        Lesson(
            id: dto.id,
            lessonRef: dto.lessonRef,
            missions: dto.missions.map(missionToDomain),
            status: statusToDomain(dto.status),
            unlockedAt: dto.unlockedAt.flatMap(ISO8601.parse),
            completedAt: dto.completedAt.flatMap(ISO8601.parse),
            lastScore: dto.lastScore.map(scoreToDomain),
            scenario: scenarioToDomain(dto.scenario),
            context: LessonContext(id: dto.context.id, name: dto.context.name),
            topic: LessonTopic(id: dto.topic.id, name: dto.topic.name),
            // Backend ships `checkpoint: { type, message }` with camelCase types
            // (`quality`, `perDim`, `pathProgress`). The SDK currently drops the
            // field during decode — update `AperoServiceKitSwift.Lesson` to expose
            // `checkpoint: LessonCheckpoint?` (shape `{ type: String, message: String }`),
            // then swap the line below for `dto.checkpoint.flatMap(checkpointToDomain)`
            // and uncomment the helper. Unknown `type` values yield `nil`, so an
            // out-of-date client gracefully drops checkpoints it can't interpret.
            checkpoint: nil
        )
    }

    // Uncomment when the SDK exposes `Lesson.checkpoint`:
    //
    // private static func checkpointToDomain(_ dto: AperoServiceKitSwift.LessonCheckpoint) -> LessonCheckpoint? {
    //     guard let type = LessonCheckpointType(rawValue: dto.type) else { return nil }
    //     return LessonCheckpoint(type: type, message: dto.message)
    // }

    private static func missionToDomain(_ dto: Mission) -> LessonMission {
        LessonMission(id: dto.id, title: dto.title, intro: dto.intro, introAudioUrl: dto.introAudioUrl, order: dto.order ?? 0)
    }

    private static func scenarioToDomain(_ dto: Scenario) -> LessonScenario {
        LessonScenario(
            id: dto.id,
            title: dto.title,
            description: dto.description,
            backgroundImageUrl: dto.backgroundImg
        )
    }

    private static func scoreToDomain(_ dto: LessonLastScore) -> LessonScore {
        LessonScore(
            overallScore: dto.overallScore,
            d1Pronunciation: dto.d1Pronunciation,
            d2Fluency: dto.d2Fluency,
            d3Grammar: dto.d3Grammar,
            d4Vocabulary: dto.d4Vocabulary,
            d5Task: dto.d5Task,
            d6Register: dto.d6Register,
            topTip: dto.topTip
        )
    }

    private static func statusToDomain(_ status: AperoServiceKitSwift.LessonStatus) -> LessonStatus {
        switch status {
        case .available: return .available
        case .locked: return .locked
        case .completed: return .completed
        case .upcoming: return .upcoming
        //@unknown default: return .locked
        }
    }

    static func detailToDomain(_ dto: AperoServiceKitSwift.LessonDetail) -> LessonDetail {
        LessonDetail(
            id: dto.id,
            lessonRef: dto.lessonRef,
            intro: dto.intro,
            introAudioUrl: dto.introAudioUrl,
            timeTalk: dto.timeTalk,
            timeQuiz: dto.timeQuiz,
            scenario: scenarioToDomain(dto.scenario),
            level: CEFRLevel(rawValue: dto.level.code) ?? .a1,
            missions: dto.missions.map(missionToDomain),
            vocabulary: dto.vocabulary.map(vocabularyToDomain),
            phrases: dto.phrases.map(phraseToDomain),
            questions: dto.questions.map(questionToDomain)
        )
    }

    private static func vocabularyToDomain(_ dto: AperoServiceKitSwift.Vocabulary) -> LessonVocabulary {
        LessonVocabulary(id: dto.id, display: dto.vocabularyDisplay, wordType: dto.wordType, definition: dto.definitionTarget, phonetic: dto.phonetic, audioUrl: dto.audioUrl, order: dto.order ?? 0)
    }

    private static func phraseToDomain(_ dto: AperoServiceKitSwift.Phrase) -> LessonPhrase {
        LessonPhrase(id: dto.id, text: dto.text, audioUrl: dto.audioUrl, order: dto.order ?? 0)
    }

    private static func questionToDomain(_ dto: AperoServiceKitSwift.Question) -> LessonQuestion {
        LessonQuestion(id: dto.id, type: questionTypeToDomain(dto.type), order: dto.order ?? 0, prompt: dto.prompt, quizTime: dto.quizTime, payload: payloadToDomain(dto.payload))
    }

    private static func questionTypeToDomain(_ type: AperoServiceKitSwift.QuizType) -> LessonQuestionType {
        switch type {
        case .mcq: return .mcq
        case .readAloud: return .readAloud
        case .sentenceBuild: return .sentenceBuild
        }
    }

    private static func payloadToDomain(_ payload: AperoServiceKitSwift.QuizPayload) -> LessonQuizPayload {
        switch payload {
        case .mcq(let options, let correctIndex): return .mcq(options: options, correctIndex: correctIndex)
        case .readAloud(let promptDisplay): return .readAloud(promptDisplay: promptDisplay)
        case .sentenceBuild(let wordGiven, let examples): return .sentenceBuild(wordsGiven: wordGiven, examples: examples)
        case .unknown: return .mcq(options: [], correctIndex: 0)
        }
    }
}

