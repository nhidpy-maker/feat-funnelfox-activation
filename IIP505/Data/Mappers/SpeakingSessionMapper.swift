//
//  SpeakingSessionMapper.swift
//  IIP505
//
//  Updated by QuanTA on 26/5/26.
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

    /// API v2 — `LessonScore` shape nested: `lessonScore { scores, count, dims, … }` + `lesson` + `nextLesson`.
    static func toDomain(_ dto: AperoServiceKitSwift.LessonScore) -> SessionScore {
        let detail = dto.lessonScore
        return SessionScore(
            lessonId:        detail.lessonId,
            overallScore:    detail.scores.lScore,
            vScore:          detail.scores.vScore,
            pScore:          detail.scores.pScore,
            mScore:          detail.scores.mScore,
            d1Pronunciation: detail.dims.d1.score,
            d2Fluency:       detail.dims.d2.score,
            d3Grammar:       detail.dims.d3.score,
            d4Vocabulary:    detail.dims.d4.score,
            d5Task:          detail.dims.d5.score,
            d6Register:      detail.dims.d6.score,
            subDims: [
                "D1": detail.dims.d1.subScores,
                "D2": detail.dims.d2.subScores,
                "D3": detail.dims.d3.subScores,
                "D4": detail.dims.d4.subScores,
                "D5": detail.dims.d5.subScores,
                "D6": detail.dims.d6.subScores,
            ],
            vocabCompleted:   detail.count.vocabCompleted,
            vocabTotal:       detail.count.vocabTotal,
            phraseCompleted:  detail.count.phraseCompleted,
            phraseTotal:      detail.count.phraseTotal,
            missionCompleted: detail.count.missionCompleted,
            missionTotal:     detail.count.missionTotal,
            topMistakesTotal: detail.count.topMistakesTotal,
            vocabScores:      detail.vocabScores,
            phraseScores:     detail.phraseScores,
            missionScores:    detail.missionScores,
            weakestDim:       detail.weakestDim,
            weakestSubDim:    detail.weakestSubDim,
            summary:          detail.summary,
            topTip:           detail.toptip,
            topMistakes:      detail.topMistakes.map {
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
