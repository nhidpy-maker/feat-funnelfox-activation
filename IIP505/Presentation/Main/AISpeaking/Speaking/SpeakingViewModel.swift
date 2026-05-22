//
//  SpeakingViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import FactoryKit
import Foundation
import os

enum HintSource: Sendable {
    case manual
    case auto
}

enum HintDismissReason: Sendable {
    case autoTimeout
    case micPressed
    case userTap
    case mascotStartedTTS
}

@MainActor
@Observable
final class SpeakingViewModel: BaseViewModel {

    private(set) var level: CEFRLevel
    private(set) var isTimerVisible: Bool = false
    private(set) var isTimerRunning: Bool = false
    private(set) var isMascotSpeaking: Bool = false
    private(set) var isSessionEnded: Bool = false
    private(set) var areControlsVisible: Bool = false
    var talkDurationSec: Int { level.talkDurationInSec }

    private(set) var hintContent: String? = nil
    private(set) var scaffoldCounter: Int = 0
    private(set) var isHintCooldownActive: Bool = false
    private var currentHintSource: HintSource?
    private var hintAutoFadeTask: Task<Void, Never>?
    private var hintCooldownTask: Task<Void, Never>?
    private var idleWatcherTask: Task<Void, Never>?
    private var controlsAutoHideTask: Task<Void, Never>?

    private let speakingUseCase: any SpeakingUseCase
    private let speakingSessionUseCase: any SpeakingSessionUseCase
    private let audioPlayer: any AudioPlayer

    private(set) var liveTranscript: String = ""
    private(set) var sessionTranscript: String = ""
    private(set) var botText: String = ""
    private(set) var sessionScore: SessionScore?
    private(set) var completedQuizIds: [String] = []
    private(set) var isSpeechAvailable: Bool = false
    private(set) var isRecording: Bool = false
    private var sessionStartTime: Date?
    private var collectedRecordingOutput: [RecordingOutput] = []
    private var recordingTask: Task<Void, Never>?
    private var sessionStreamTask: Task<Void, Never>?
    private let lessonId: String

    var isHintBubbleVisible: Bool {
        !isSessionEnded && isTimerVisible && areControlsVisible
    }

    var userDisplayText: String {
        isRecording ? liveTranscript : sessionTranscript
    }

    init(
        lessonId: String,
        level: CEFRLevel = .a1,
        speakingUseCase: any SpeakingUseCase,
        speakingSessionUseCase: any SpeakingSessionUseCase,
        audioPlayer: any AudioPlayer
    ) {
        self.lessonId = lessonId
        self.level = level
        self.speakingUseCase = speakingUseCase
        self.speakingSessionUseCase = speakingSessionUseCase
        self.audioPlayer = audioPlayer
    }

    func startSession() {
        isTimerVisible = true
        isTimerRunning = false
        isSessionEnded = false
        scaffoldCounter = 0
        areControlsVisible = true
        scheduleControlsAutoHide()

        Task {
            isSpeechAvailable = await speakingUseCase.requestPermission()
        }

        sessionStreamTask = Task {
            await beginConversation()
        }
    }

    func userDidTapScreen() {
        guard !isSessionEnded else { return }
        areControlsVisible = true
        // Pause auto-hide khi hint bubble đang hiện; hint dismiss sẽ resume
        if hintContent == nil {
            scheduleControlsAutoHide()
        } else {
            cancelControlsAutoHide()
        }
    }

    private func scheduleControlsAutoHide() {
        cancelControlsAutoHide()
        controlsAutoHideTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, !isSessionEnded else { return }
            areControlsVisible = false
        }
    }

    private func cancelControlsAutoHide() {
        controlsAutoHideTask?.cancel()
        controlsAutoHideTask = nil
    }

    func mascotDidStartSpeaking() {
        isMascotSpeaking = true
        isTimerRunning = false
        if hintContent != nil {
            dismissHint(reason: .mascotStartedTTS)
        }
        cancelIdleWatcher()
    }

    func mascotDidFinishSpeaking() {
        isMascotSpeaking = false
        guard !isSessionEnded, isTimerVisible else { return }
        isTimerRunning = true
        startIdleWatcher()
    }

    func userDidPressMic() {
        cancelIdleWatcher()
        if hintContent != nil {
            dismissHint(reason: .micPressed)
        }
        cancelHintCooldown()
    }

    func userDidStartRecording() {
        AppLogger.app.info(
            "Start recording — sessionEnded=\(self.isSessionEnded) speechAvailable=\(self.isSpeechAvailable)"
        )
        guard !isSessionEnded, isSpeechAvailable else {
            AppLogger.app.warning(
                "userDidStartRecording: guard failed, recording blocked"
            )
            return
        }

        userDidPressMic()

        stopRecordingTask?.cancel()
        recordingTask?.cancel()
        liveTranscript = ""
        isRecording = true

        recordingTask = Task {
            do {
                let stream = try await speakingUseCase.startListening()
                for await transcript in stream {
                    guard !Task.isCancelled else { break }
                    liveTranscript = transcript.text
                }
            } catch {
                AppLogger.app.error(
                    "STT start listening failed: \(error.localizedDescription)"
                )
                isRecording = false
            }
        }
    }

    private var stopRecordingTask: Task<Void, Never>?

    func userDidStopRecording() {
        AppLogger.app.info("Stop recording")
        guard isRecording else { return }

        sessionTranscript = ""
        isRecording = false

        stopRecordingTask = Task {
            try? await Task.sleep(for: .seconds(1.0))
            guard !Task.isCancelled else { return }

            let audioUrl = await speakingUseCase.stopListening()

            _ = await recordingTask?.value
            recordingTask = nil

            let committed = liveTranscript.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            guard !committed.isEmpty else {
                AppLogger.app.warning("STT: no text detected in this recording")
                return
            }

            let output = RecordingOutput(
                audioFileUrl: audioUrl,
                transcript: committed
            )
            collectedRecordingOutput.append(output)

            AppLogger.app.info("STT committed: \"\(committed)\"")
            sessionTranscript = committed
            AppLogger.app.info(
                "STT session transcript: \"\(self.sessionTranscript)\", audio: \(audioUrl?.lastPathComponent ?? "nil")"
            )

            // Kick off user turn SSE stream
            guard let cid = self.conversationId else { return }
            self.sessionStreamTask?.cancel()
            self.sessionStreamTask = Task {
                let stream = self.speakingSessionUseCase.streamUserTurn(
                    conversationId: cid,
                    transcript: committed,
                    audioFileURL: audioUrl
                )
                await self.handleStream(stream)
            }
        }
    }

    func didTapHintBubble() {
        if hintContent == nil {
            requestHint(source: .manual)
        } else {
            dismissHint(reason: .userTap)
        }
    }

    func handleTimesUp() {
        endSession()
    }

    func tapFinishEarly() {
        endSession()
    }

    func confirmExit() {
        endSession()
    }

    func requestHint(source: HintSource) {
        guard !isSessionEnded else { return }

        switch source {
        case .manual:
            guard !isMascotSpeaking else { return }
            showHint(source: .manual)

        case .auto:
            // US-03 AC2(b)
            guard !isMascotSpeaking,
                hintContent == nil,
                !isHintCooldownActive
            else { return }
            showHint(source: .auto)
        }
    }

    private func showHint(source: HintSource) {
        hintContent = "Try: Nice to meet you too, Jamie."

        currentHintSource = source
        scaffoldCounter += 1

        // Khi hint bubble hiện, force show controls & pause auto-hide
        areControlsVisible = true
        cancelControlsAutoHide()

        cancelIdleWatcher()

        hintAutoFadeTask?.cancel()
        hintAutoFadeTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, hintContent != nil else { return }
            dismissHint(reason: .autoTimeout)
        }
    }

    func dismissHint(reason: HintDismissReason) {
        guard hintContent != nil else { return }
        let wasAuto = (currentHintSource == .auto)

        hintContent = nil
        currentHintSource = nil
        hintAutoFadeTask?.cancel()

        // BR11:
        if wasAuto, reason != .micPressed {
            startHintCooldown()
        }

        if !isMascotSpeaking, !isSessionEnded, isTimerVisible {
            startIdleWatcher()
        }

        // Resume auto-hide controls sau khi hint dismiss
        if !isSessionEnded, areControlsVisible {
            scheduleControlsAutoHide()
        }
    }

    private func startIdleWatcher() {
        cancelIdleWatcher()
        idleWatcherTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            requestHint(source: .auto)
        }
    }

    private func cancelIdleWatcher() {
        idleWatcherTask?.cancel()
        idleWatcherTask = nil
    }

    private func startHintCooldown() {
        cancelHintCooldown()
        isHintCooldownActive = true
        hintCooldownTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(15))
            guard !Task.isCancelled else { return }
            isHintCooldownActive = false
        }
    }

    private func cancelHintCooldown() {
        hintCooldownTask?.cancel()
        hintCooldownTask = nil
        isHintCooldownActive = false
    }

    private func endSession() {
        sessionStreamTask?.cancel()
        sessionStreamTask = nil

        if isRecording {
            recordingTask?.cancel()
            recordingTask = nil
            isRecording = false
        }

        isTimerRunning = false
        isSessionEnded = true
        cancelIdleWatcher()
        cancelHintCooldown()
        cancelControlsAutoHide()
        hintAutoFadeTask?.cancel()
        hintContent = nil
        currentHintSource = nil

        let recordingOutput = collectedRecordingOutput
        let duration = Int(-(sessionStartTime?.timeIntervalSinceNow ?? 0))
        Task {
            let fullTranscript = recordingOutput.map(\.transcript).joined(separator: " ")
            let result = SpeakingSessionResult(
                sessionId: UUID().uuidString,
                recordingOutputs: recordingOutput,
                fullTranscript: fullTranscript,
                durationSeconds: duration,
                completedAt: Date()
            )
            try? await speakingUseCase.saveSession(result)
        }

        AppLogger.app.info("Ended speaking session: \(recordingOutput)")
    }

    // MARK: - SSE Session Flow

    private var conversationId: String?

    private func beginConversation() async {
        do {
            let cid = try await speakingSessionUseCase.createConversation(lessonId: lessonId)
            conversationId = cid
            AppLogger.app.info("Conversation created: \(cid)")
            let stream = speakingSessionUseCase.streamOpeningTurn(conversationId: cid)
            await handleStream(stream)
        } catch {
            AppLogger.app.error("beginConversation failed: \(error.localizedDescription)")
        }
    }

    private func handleStream(_ stream: AsyncThrowingStream<SpeakingSessionEvent, Error>) async {
        do {
            for try await event in stream {
                try Task.checkCancellation()
                await handleEvent(event)
            }
        } catch is CancellationError {
            // Normal exit — task was cancelled
        } catch {
            AppLogger.app.error("Stream error: \(error.localizedDescription)")
        }
    }

    private func handleEvent(_ event: SpeakingSessionEvent) async {
        switch event {
        case .textChunk(let chunk):
            botText += chunk

        case .turnComplete(let text, let hint, _):
            if let text { botText = text }
            if let hint { hintContent = hint }
            mascotDidFinishSpeaking()

        case .ttsReady(let url):
            mascotDidStartSpeaking()
            try? await audioPlayer.play(.remote(url))
            mascotDidFinishSpeaking()

        case .ttsUnavailable:
            let text = botText
            guard !text.isEmpty else { return }
            mascotDidStartSpeaking()
            try? await speakingUseCase.speak(text)
            mascotDidFinishSpeaking()

        case .sessionFinished(let quizIds):
            AppLogger.app.info("Session finished — quizIds: \(quizIds)")
            await scoreAndFinish(quizIds: quizIds)

        case .error(let msg):
            AppLogger.app.error("Session event error: \(msg)")
        }
    }

    private func scoreAndFinish(quizIds: [String]) async {
        guard let cid = conversationId else { return }
        do {
            let score = try await speakingSessionUseCase.scoreLesson(conversationId: cid)
            sessionScore = score
            AppLogger.app.info("Session scored — overall: \(score.overallScore)")
        } catch {
            AppLogger.app.error("scoreLesson failed: \(error.localizedDescription)")
        }
        completedQuizIds = quizIds  // triggers navigation in the View
        endSession()
    }

    func testTTS() {
        Task {
            try? await speakingUseCase.speak(
                "Oh hey — you must be the new dev! I'm Jamie, and I'm really excited to have you on board."
            )
        }
    }
}
