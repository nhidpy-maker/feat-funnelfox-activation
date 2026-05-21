//
//  SpeechRecognitionRepositoryImpl.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//

import Foundation

@MainActor
final class STTRepositoryImpl: STTRepository {
    private let sttService: any STTService

    init(sttService: any STTService) {
        self.sttService = sttService
    }

    func requestPermission() async -> Bool {
        await sttService.requestPermission()
    }

    func startListening() async throws -> AsyncStream<SpeakingTranscript> {
        let sttStream = try await sttService.startRecording()

        let (outStream, outCont) = AsyncStream<SpeakingTranscript>.makeStream()
        Task {
            for await result in sttStream {
                outCont.yield(
                    SpeakingTranscript(
                        text: result.text,
                        isFinal: result.isFinal
                    )
                )
            }
            outCont.finish()
        }

        return outStream
    }

    func stopListening() async -> URL? {
        await sttService.stopRecording()
    }
}
