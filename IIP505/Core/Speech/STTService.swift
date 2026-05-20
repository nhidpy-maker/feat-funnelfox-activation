//
//  STTService.swift
//  IIP505
//
//  Created by MacMini0054 on 20/5/26.
//
#if os(iOS)
    import Foundation

    struct STTResult: Sendable {
        let text: String
        let isFinal: Bool
    }

    enum STTError: Error {
        case notAvailable
        case permissionDenied
        case audioSessionFailed(Error)
        case engineFailed(Error)

        var errorDescription: String? {
            switch self {
            case .notAvailable:
                return "Speech recognition is not available on this device."
            case .permissionDenied:
                return "Permission to access the microphone was denied."
            case .audioSessionFailed(let error):
                return "Audio session error: \(error.localizedDescription)"
            case .engineFailed(let error):
                return "Audio engine error: \(error.localizedDescription)"
            }
        }
    }

    @MainActor
    protocol STTService: AnyObject {
        var isAvailable: Bool { get }
        var isRecording: Bool { get }

        func requestPermission() async -> Bool
        func startRecording() async throws -> AsyncStream<STTResult>
        func stopRecording() async -> URL?
    }
#endif
