//
//  STTServiceStub.swift
//  IIP505
//
//  Created by QuangDV1 on 20/5/26.
//
#if os(iOS)
    import Foundation

    @MainActor
    final class STTServiceStub: STTService {
        var isAvailable: Bool { false }
        var isRecording: Bool { false }

        func requestPermission() async -> Bool { false }
        func startRecording() async throws -> AsyncStream<STTResult> {
            throw STTError.notAvailable
        }
        func stopRecording() async -> URL? { nil }
    }

#endif
