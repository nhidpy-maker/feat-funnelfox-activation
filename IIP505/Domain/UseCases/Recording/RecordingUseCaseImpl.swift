//
//  SpeakingUseCaseImpl.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//

import Foundation

nonisolated final class RecordingUseCaseImpl: RecordingUseCase {
    private let sttRepo: any STTRepository
    private let ttsRepo: any TTSRepository

    init(sttRepo: any STTRepository, ttsRepo: any TTSRepository, )
    {
        self.sttRepo = sttRepo
        self.ttsRepo = ttsRepo
    }

    func requestPermission() async -> Bool {
        await sttRepo.requestPermission()
    }

    func startListening() async throws -> AsyncStream<SpeakingTranscript> {
        try await sttRepo.startListening()
    }

    func stopListening() async -> URL? {
        await sttRepo.stopListening()
    }

    func saveSession(_ result: SpeakingSessionResult) async throws {

    }

    func speak(_ text: String) async throws {
        try await ttsRepo.speak(text)
    }

    func stopSpeaking() {
        ttsRepo.stop()
    }
}
