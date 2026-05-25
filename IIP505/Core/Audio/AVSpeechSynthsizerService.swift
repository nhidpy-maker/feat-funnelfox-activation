//
//  AVSpeechSynthsizerService.swift
//  IIP505
//
//  Created by QuangDV1 on 21/5/26.
//

import AVFAudio
import Foundation

@MainActor
final class AVSpeechSynthesizerService: NSObject, TTSService {
    private(set) var isSpeaking: Bool = false
    private let synthsizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<Void, Error>?

    override init() {
        super.init()
        synthsizer.delegate = self
    }

    func speak(_ text: String) async throws {
        stops()

        try? AVAudioSession.sharedInstance().setCategory(
            .playback,
            mode: .spokenAudio
        )
        try? AVAudioSession.sharedInstance().setActive(true)

        isSpeaking = true
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice.setVoice()
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.pitchMultiplier = 1.0

        try await withCheckedThrowingContinuation {
            (cont: CheckedContinuation<Void, Error>) in
            self.continuation = cont
            synthsizer.speak(utterance)
        }
    }

    func stops() {
        synthsizer.stopSpeaking(at: .immediate)
        if continuation != nil {
            finish(with: .failure(TTSError.cancelled))
        }
        isSpeaking = false
    }

    private func finish(with result: Result<Void, Error>) {
        guard let cont = continuation else { return }
        continuation = nil
        isSpeaking = false
        switch result {
        case .success: cont.resume()
        case .failure(let error): cont.resume(throwing: error)
        }
    }

}

extension AVSpeechSynthesizerService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in self.finish(with: .success(())) }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in self.finish(with: .failure(TTSError.cancelled)) }
    }
}

extension AVSpeechSynthesisVoice {
    static func setVoice() -> AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.gender == .male && $0.language.hasPrefix("en") }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
            .first
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }
}
