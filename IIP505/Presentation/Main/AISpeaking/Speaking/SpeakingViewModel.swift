//
//  SpeakingViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import FactoryKit
import Foundation
import os

enum SessionEndReason {
    case timeout, userFinishedEarly, streamFinished, userExited
}

@MainActor
@Observable
final class SpeakingViewModel: BaseViewModel {
    let sessionManager = SessionManager()
    let controlManager = ControlManager()
    let hintManager = HintManager()
    let missionManager = MisionManager()
    let timerManager: TimerManager
    let recordingManager: RecordingManager

    private(set) var lessonDetail: LessonDetail?
    private var audioPlaybackTask: Task<Void, Never>?

    let level: CEFRLevel
    private let lessionId: String
    private let recordingUseCase: any RecordingUseCase
    private let speakingSessionUseCase: any SpeakingSessionUseCase
    private let lessionDetailUseCase: GetLessonDetailUseCase
    let audioPlayer: any AudioPlayer

    var onDisplayToast: ((ToastModel) -> Void)?

    var userDisplayText: String {
        recordingManager.isRecording
            ? recordingManager.liveTranscript : sessionManager.userTranscript
    }

    init(
        lessionId: String,
        level: CEFRLevel = .a1,
        recordingUseCase: any RecordingUseCase,
        speakingSessionUseCase: any SpeakingSessionUseCase,
        lessionDetailUseCase: GetLessonDetailUseCase,
        audioPLayer: any AudioPlayer
    ) {
        self.lessionId = lessionId
        self.level = level
        self.recordingUseCase = recordingUseCase
        self.speakingSessionUseCase = speakingSessionUseCase
        self.lessionDetailUseCase = lessionDetailUseCase
        self.audioPlayer = audioPLayer

        self.timerManager = TimerManager(
            durationInSeconds: level.talkDurationInSec
        )
        self.recordingManager = RecordingManager(
            recordingUseCase: recordingUseCase
        )

        setupBinding()
    }

    private func setupBinding() {
        hintManager.isMicPressed = { [weak self] in
            self?.recordingManager.isRecording ?? false
        }

        hintManager.isTTSPlaying = { [weak self] in
            self?.sessionManager.isMascotSpeaking ?? false
        }

        timerManager.onTimeUp = { [weak self] in
            self?.handleSessionEnd(reason: .timeout)
        }

        recordingManager.onBargeIn = { [weak self] in
            self?.mascotDidFinishSpeaking()
        }

        recordingManager.onRecordingTooShort = { [weak self] in
            self?.onDisplayToast?(
                ToastModel(
                    message: "Speaking too short. Try again",
                    type: ToastType.warning
                )
            )
        }

        recordingManager.onSpeechNotRecognized = { [weak self] in
            self?.onDisplayToast?(
                ToastModel(
                    message: "Please speak clearly. Try again.",
                    type: ToastType.warning
                )
            )
        }

        missionManager.onMissionMoment = { [weak self] in
            self?.onDisplayToast?(
                ToastModel(
                    message: "Your mission moment",
                    type: ToastType.info
                )
            )
        }

        missionManager.onMissionCompleted = { [weak self] in
            self?.onDisplayToast?(
                ToastModel(
                    message: "Mission completed",
                    type: ToastType.success
                )
            )
        }

        recordingManager.onRecordingFinished = {
            [weak self] transcript, audioUrl in
            self?.sessionManager.setUserTranscript(transcript)
            self?.sessionManager.addRecordingOutput(
                audioUrl: audioUrl,
                transcript: transcript
            )
            self?.sendUserTurn(transcript: transcript, audioFileUrl: audioUrl)
        }
    }

    func startSession() {
        controlManager.showControls(for: 5.0)

        sessionManager.sessionStreamTask = Task {
            async let fetchTask: () = fetchLessionDetail()
            async let permissionTask: () = recordingManager.requestPermission()

            await fetchTask
            await permissionTask
            await beginConversation()
        }
    }

    func pauseSession() {
        timerManager.pause()
        sessionManager.setMascotSpeaking(false)
        audioPlaybackTask?.cancel()
        audioPlayer.stop()
    }

    // AC4.2: Tap "Keep going" trong popup -> Reset timer, resume countdown + TTS
    func resumeSession() {
        timerManager.resume()
        controlManager.showControls(for: 5.0)
    }

    private func beginConversation() async {
        do {
            let conversationId =
                try await speakingSessionUseCase.createConversation(
                    lessonId: lessionId
                )
            sessionManager.startSession(conversationId: conversationId)
            timerManager.start()

            // AC1.2: Mascot intro TTS
            let stream = speakingSessionUseCase.streamOpeningTurn(
                conversationId: conversationId
            )
            try await handleStream(stream)
        } catch {
            AppLogger.app.error("Failed to start conversation: \(error)")
        }

    }

    private func handleSessionEnd(reason: SessionEndReason) {
        guard !sessionManager.isEnded else { return }

        sessionManager.endSession()
        timerManager.pause()
        hintManager.cancelIdle()
        recordingManager.cancelAll()
        controlManager.hideControls()
        audioPlaybackTask?.cancel()
        audioPlayer.stop()

        if reason == .userExited { return }

        let useCase = self.recordingUseCase
        let isEnoughTurns = sessionManager.turnCount > 2

        Task.detached { [weak self] in
            await self?.sessionManager.saveSession(usecase: useCase)

            // AC11.4: Session <= 2 turn -> Skip Quiz. Navigate Summary.
            if isEnoughTurns {
                await self?.scoreAndFinish()
            } else {
                await MainActor.run {
                    AppLogger.app.info(
                        "Session <= 2 turns. Skipping Quiz API. Ready to navigate to Summary."
                    )
                }
            }
        }
    }

    private func sendUserTurn(transcript: String, audioFileUrl: URL?) {
        guard let conversationId = sessionManager.conversationId else { return }
        sessionManager.increaseTurnCount()

        sessionManager.setMascotTranscript("")
        sessionManager.sessionStreamTask?.cancel()
        // AC11.5: Turn user đang upload khi end -> Đợi turn cuối complete rồi mới end
        sessionManager.sessionStreamTask = Task {
            // AC2.8 & AC12.4: Network drop khi upload audio -> Retry exponential 1s/2s/4s
            let maxRetries = 3
            let delays: [UInt64] = [1, 2, 4]

            for attempt in 0...maxRetries {
                do {
                    let stream = speakingSessionUseCase.streamUserTurn(
                        conversationId: conversationId,
                        transcript: transcript,
                        audioFileURL: audioFileUrl
                    )

                    try await handleStream(stream)
                    return
                } catch {
                    if attempt < maxRetries {
                        AppLogger.app.warning(
                            "Upload failed. Retrying in \(delays[attempt])s"
                        )
                        try? await Task.sleep(for: .seconds(delays[attempt]))
                    } else {
                        AppLogger.app.error(
                            "Upload failed after retrying: \(error)"
                        )
                        onDisplayToast?(
                            ToastModel(
                                message:
                                    "Error while uploading your response. Please try again.",
                                type: ToastType.error,
                            )
                        )
                    }
                }
            }
        }
    }

    private func handleStream(
        _ stream: AsyncThrowingStream<SpeakingSessionEvent, Error>
    ) async throws {
        for try await event in stream {
            try Task.checkCancellation()
            handleEvent(for: event)
        }
    }

    private func handleEvent(for event: SpeakingSessionEvent) {
        guard !sessionManager.isEnded else { return }
        
        switch event {
        case .textChunk(let chunk): sessionManager.appendMascotText(chunk)
        case .turnComplete(
            let text,
            let hint,
            let missionMoment,
            let completedMission
        ):
            if let text { sessionManager.setMascotTranscript(text) }
            hintManager.updateCachedHint(hint ?? "")

            if !completedMission.isEmpty {
                // AC8.4 & AC11.5.2: Mission completed (full)
                missionManager.completeMission()
                // TODO (AC11.2): 3/3 missions completed (full) -> Trigger end Talk ngay (không đợi hết time)
            }

            if missionMoment {
                // AC8.3 & AC11.5.1: Mission moment detected -> Hiển thị banner
                missionManager.triggerMissionMoment()
            }
        // TODO (AC8.5 & AC11.5.3): Mission partial -> Banner mờ "Keep going", mở thêm 1-2 turn
        case .ttsReady(let url):
            mascotDidStartSpeaking()

            // AC8.2: Render mascot response -> Mascot TTS + lip-sync
            audioPlaybackTask?.cancel()
            audioPlaybackTask = Task { @MainActor [weak self] in
                guard let self else { return }
                try? await self.audioPlayer.play(.remote(url))

                guard !Task.isCancelled else { return }
                self.mascotDidFinishSpeaking()
            }
        case .ttsUnavailable:
            // AC12.1: TTS service fail -> Subtitle text-only render (no voice). MIC vẫn enable.
            mascotDidStartSpeaking()
            let text = sessionManager.mascotTranscript

            audioPlaybackTask?.cancel()
            audioPlaybackTask = Task { @MainActor [weak self] in
                guard let self else { return }
                try? await self.audioPlayer.play(.tts(text))

                guard !Task.isCancelled else { return }
                self.mascotDidFinishSpeaking()
            }
        case .sessionFinished(let quizIds):
            AppLogger.app.info("Received sessionFinished event")
            sessionManager.setCompletedQuizIds(quizIds)
            handleSessionEnd(reason: .streamFinished)
        case .error(let msg):
            AppLogger.app.error("SSE error: \(msg)")
        }
    }

    func userDidTapScreen() {
        // AC3.1: Tap màn hình -> Hiển thị controls
        controlManager.showControls(for: 5.0)
        timerManager.forceShowForControls()
    }

    func userDidPressMic() {
        // AC1.3: Tap MIC khi mascot đang nói -> MIC bị chặn interaction
        guard !sessionManager.isEnded, recordingManager.isSpeechAvailable else {
            return
        }

        // AC3.4: Press MIC trong 5s controls -> Controls ẩn ngay
        controlManager.hideControls()
        hintManager.resetLoopCount()
        hintManager.dismissHint(isMicPressed: true)
        recordingManager.holdMic(isTTSPLaying: sessionManager.isMascotSpeaking)
    }

    // AC2.2: Release MIC -> Upload audio. Xử lý turn
    func userDidReleaseMic() { recordingManager.releaseMic() }

    func didTapHintBubble() {
        if hintManager.isHintBubbleVisible {
            hintManager.dismissHint(isMicPressed: false)
        } else {
            hintManager.triggerManualHint()
        }
    }

    // AC4.1: Tap X button -> Leaving popup (pause session, wait for Keep going/Leave anyway)
    func tapFinishEarly() { handleSessionEnd(reason: .userFinishedEarly) }

    // AC4.3: Tap "Leave anyway" -> Navigate back (KHÔNG về Home, KHÔNG vào Quiz)
    func confirmExit() { handleSessionEnd(reason: .userExited) }

    func mascotDidStartSpeaking() {
        sessionManager.setMascotSpeaking(true)
        // AC10.6: Pause countdown khi mascot đang nói
        timerManager.pause()
        hintManager.cancelIdle()
        hintManager.dismissHint(isMicPressed: false)
    }

    // AC1.4: Mascot done -> Enable MIC, Start countdown timer ngầm
    func mascotDidFinishSpeaking() {
        sessionManager.setMascotSpeaking(false)
        timerManager.resume()
        // AC5.1: Start idle counter
        hintManager.startIdleCounter()
    }

    private func fetchLessionDetail() async {
        do {
            lessonDetail = try await lessionDetailUseCase.execute(lessionId)
        } catch {
            AppLogger.app.error("Error fetching lesson detail: \(error)")
        }
    }

    private func scoreAndFinish() async {
        guard let conversationId = sessionManager.conversationId else { return }
        do {
            let score = try await speakingSessionUseCase.scoreLesson(
                conversationId: conversationId
            )
            AppLogger.app.info(
                "Session scored — overall: \(score.overallScore)"
            )
        } catch {
            AppLogger.app.error(
                "scoreLesson failed: \(error.localizedDescription)"
            )
        }
    }
}
