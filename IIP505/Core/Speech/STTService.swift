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
    case audiSessionFailed(Error)
    case engineFailed(Error)
}

@MainActor
protocol STTService: AnyObject {
    var isAvailable: Bool { get }
    var isRecording: Bool { get }
    
    func startRecording() async throws -> AsyncStream<STTResult>
    func stopRecording() async
}
#endif
