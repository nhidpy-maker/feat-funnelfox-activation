//
//  SpeakingSessionMapper.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated enum SpeakingSessionMapper {

    static func toDomain(_ event: LearningStreamEvent) -> SpeakingSessionEvent {
        switch event {
        case .streamChunk(content: let text):
            return .textChunk(text)
        case .lessonTurn(let payload):
            return .turnComplete(
                botText: payload.botText,
                hint: payload.hint,
                missionMoment: payload.flags.missionMoment,
                completedMissions: payload.flags.justCompleted
            )
        case .ttsReady(audioUrl: let urlString):
            guard let url = URL(string: urlString) else { return .ttsUnavailable }
            return .ttsReady(url)
        case .ttsError, .ttsTimeout:
            return .ttsUnavailable
        case .streamEnd(text: _, audioUrl: _, isFinished: let isFinished, selectedQuizIds: let quizIds, reason: _):
            return isFinished
                ? .sessionFinished(quizIds: quizIds)
                : .error("Stream ended unexpectedly")
        case .error(message: let msg):
            return .error(msg)
        @unknown default:
            return .error("Unknown stream event")
        }
    }

    /// API v2 — `LessonScore` shape mới: flat fields + counters + mistakes + lesson + nextLesson.
    static func toDomain(_ dto: AperoServiceKitSwift.LessonScore) -> SessionScore {
        SessionScore(
            overallScore:     dto.overallScore,
            d1Pronunciation:  dto.d1Pronunciation,
            d2Fluency:        dto.d2Fluency,
            d3Grammar:        dto.d3Grammar,
            d4Vocabulary:     dto.d4Vocabulary,
            d5Task:           dto.d5Task,
            d6Register:       dto.d6Register,
            summary:          dto.summary,
            topTip:           dto.topTip,
            wordCorrect:      dto.wordCorrect,
            wordTotal:        dto.wordTotal,
            phraseCorrect:    dto.phraseCorrect,
            phraseTotal:      dto.phraseTotal,
            missionCompleted: dto.missionCompleted,
            missionTotal:     dto.missionTotal,
            mistakes: dto.mistakes?.map {
                SessionScoreMistake(wrong: $0.wrong, correct: $0.correct)
            },
            lessonInfo: dto.lesson.map {
                SessionScoreLessonInfo(
                    scenarioTitle: $0.scenarioTitle,
                    contextName:   $0.contextName,
                    topicName:     $0.topicName,
                    level:         $0.level
                )
            },
            nextLesson: dto.nextLesson.map {
                SessionScoreNextLesson(
                    lessonId:      $0.lessonId,
                    scenarioTitle: $0.scenarioTitle,
                    contextName:   $0.contextName,
                    topicName:     $0.topicName,
                    level:         $0.level
                )
            }
        )
    }
}
