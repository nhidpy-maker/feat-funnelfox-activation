//
//  SpeakingSessionResult.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//

import Foundation

nonisolated struct SpeakingSessionResult: Sendable {
    let sessionId: String
    let recordingOutputs: [RecordingOutput]
    let fullTranscript: String
    let durationSeconds: Int
    let completedAt: Date
}
