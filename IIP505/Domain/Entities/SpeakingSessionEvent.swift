//
//  SpeakingSessionEvent.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import Foundation

enum SpeakingSessionEvent: Sendable {
    case textChunk(String)
    case turnComplete(botText: String?, hint: String?, missionMoment: Bool, completedMissions: [String])
    case ttsReady(URL)
    case ttsUnavailable
    case sessionFinished(quizIds: [String])
    case error(String)
}
