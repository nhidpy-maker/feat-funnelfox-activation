//
//  SpeakingUseCaseImpl.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//

import Foundation

nonisolated final class SpeakingUseCaseImpl: SpeakingUseCase {
    private let speechRecognitionRepo: any SpeechRecognitionRepository
    
    init(speechRecognitionRepo: any SpeechRecognitionRepository) {
        self.speechRecognitionRepo = speechRecognitionRepo
    }
    
    func requestPermission() async -> Bool {
        await speechRecognitionRepo.requestPermission()
    }
    
    func startListening() async throws -> AsyncStream<SpeakingTranscript> {
        try await speechRecognitionRepo.startListening()
    }
    
    func stopListening() async -> URL? {
        await speechRecognitionRepo.stopListening()
    }
    
    func saveSession(_ result: SpeakingSessionResult) async throws {
        
    }
}
