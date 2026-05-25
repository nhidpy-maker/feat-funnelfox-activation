//
//  SpeakingUseCase.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//

import Foundation

protocol RecordingUseCase: Sendable {
    func requestPermission() async -> Bool
    func startListening() async throws -> AsyncStream<SpeakingTranscript>
    func stopListening() async -> URL?
    func saveSession(_ result: SpeakingSessionResult) async throws
    func speak(_ text: String) async throws
    func stopSpeaking()
}
