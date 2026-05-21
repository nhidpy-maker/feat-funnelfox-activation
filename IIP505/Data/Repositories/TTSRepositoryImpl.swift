//
//  TTSRepositoryImpl.swift
//  IIP505
//
//  Created by QuangDV1 on 21/5/26.
//

import Foundation

@MainActor
final class TTSRepositoryImpl: TTSRepository {
    private let ttsService: any TTSService
    
    init(ttsService: any TTSService) {
        self.ttsService = ttsService
    }
    
    func speak(_ text: String) async throws {
        try await ttsService.speak(text)
    }
    
    func stop() {
        ttsService.stops()
    }
    
    
}
