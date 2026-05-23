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
                missionMoment: !payload.displayMissions.isEmpty,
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
        }
    }

    static func toDomain(_ dto: AperoServiceKitSwift.LessonScore) -> SessionScore {
        let dims = dto.dims
        let overallScore = Int(
            ((dims.d1.score + dims.d2.score + dims.d3.score +
              dims.d4.score + dims.d5.score + dims.d6.score) / 6.0).rounded()
        )
        return SessionScore(
            overallScore: overallScore,
            d1Pronunciation: Int(dims.d1.score.rounded()),
            d2Fluency: Int(dims.d2.score.rounded()),
            d3Grammar: Int(dims.d3.score.rounded()),
            d4Vocabulary: Int(dims.d4.score.rounded()),
            d5Task: Int(dims.d5.score.rounded()),
            d6Register: Int(dims.d6.score.rounded()),
            summary: dto.summary,
            topTip: dto.topTip,
            weakestDimension: dto.weakestDim
        )
    }
}
