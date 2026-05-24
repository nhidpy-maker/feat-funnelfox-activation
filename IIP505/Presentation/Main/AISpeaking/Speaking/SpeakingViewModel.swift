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
        Task { await fetchLessionDetail() }
        controlManager.showControls(for: 5.0)
        Task { await recordingManager.requestPermission() }
        sessionManager.sessionStreamTask = Task { await beginConversation() }
    }

    func pauseSession() {
        timerManager.pause()
        sessionManager.setMascotSpeaking(false)
        //        audioPlayer.stop()
    }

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

            let stream = speakingSessionUseCase.streamOpeningTurn(
                conversationId: conversationId
            )
            for try await event in stream {
                try Task.checkCancellation()
                await handleEvent(for: event)
            }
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

        if reason == .userExited { return }

        Task {
            await sessionManager.saveSession(usecase: recordingUseCase)

            // AC11.4
            if sessionManager.turnCount > 2 {
                await scoreAndFinish()
            } else {
                AppLogger.app.info(
                    "Session <= 2 turns. Skipping Quiz API. Ready to navigate to Summary."
                )
            }
        }
    }

    private func sendUserTurn(transcript: String, audioFileUrl: URL?) {
        guard let conversationId = sessionManager.conversationId else { return }
        sessionManager.increaseTurnCount()

        sessionManager.setMascotTranscript("")
        sessionManager.sessionStreamTask?.cancel()
        sessionManager.sessionStreamTask = Task {
            // AC2.8
            let maxRetries = 3
            let delays: [UInt64] = [1, 2, 4]

            for attempt in 0...maxRetries {
                do {
                    let stream = speakingSessionUseCase.streamUserTurn(
                        conversationId: conversationId,
                        transcript: transcript,
                        audioFileURL: audioFileUrl
                    )

                    for try await event in stream {
                        try Task.checkCancellation()
                        await handleEvent(for: event)
                    }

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
    ) async {
        do {
            for try await event in stream {
                try Task.checkCancellation()
                await handleEvent(for: event)
            }
        } catch {
            AppLogger.app.error(
                "handleStream failed: \(error.localizedDescription)"
            )
        }
    }

    private func handleEvent(for event: SpeakingSessionEvent) async {
        switch event {
        case .textChunk(let chunk):
            AppLogger.app.info("Received chunk event")
            sessionManager.appendMascotText(chunk)
        case .turnComplete(
            let text,
            let hint,
            let missionMoment,
            let completedMission
        ):
            AppLogger.app.info("Received turn event")
            if let text { sessionManager.setMascotTranscript(text) }
            hintManager.updateCachedHint(hint ?? "")

            if !completedMission.isEmpty {
                missionManager.completeMission()
            }

            if missionMoment {
                missionManager.triggerMissionMoment()
            }
        case .ttsReady(let url):
            AppLogger.app.info("Received ttsReady event")
            mascotDidStartSpeaking()

            Task {
                try? await audioPlayer.play(.remote(url))
                mascotDidFinishSpeaking()
            }
        case .ttsUnavailable:
            AppLogger.app.info("Received ttsUnavailable event")
            mascotDidStartSpeaking()
            //            try? await recordingUseCase.speak(sessionManager.mascotTranscript)
            try? await audioPlayer.play(.tts(sessionManager.mascotTranscript))
            mascotDidFinishSpeaking()
        case .sessionFinished(let quizIds):
            AppLogger.app.info("Received sessionFinished event")
            sessionManager.setCompletedQuizIds(quizIds)
            handleSessionEnd(reason: .streamFinished)
        case .error(let msg):
            AppLogger.app.error("SSE error: \(msg)")
        }
    }

    func userDidTapScreen() {
        controlManager.showControls(for: 5.0)
        timerManager.forceShowForControls()
    }

    func userDidPressMic() {
        guard !sessionManager.isEnded, recordingManager.isSpeechAvailable else {
            return
        }
        controlManager.hideControls()
        hintManager.resetLoopCount()
        hintManager.dismissHint(isMicPressed: true)
        recordingManager.holdMic(isTTSPLaying: sessionManager.isMascotSpeaking)
    }

    func userDidReleaseMic() { recordingManager.releaseMic() }

    func didTapHintBubble() {
        if hintManager.isHintBubbleVisible {
            hintManager.dismissHint(isMicPressed: false)
        } else {
            hintManager.triggerManualHint()
        }
    }

    func tapFinishEarly() { handleSessionEnd(reason: .userFinishedEarly) }

    func confirmExit() { handleSessionEnd(reason: .userExited) }

    func mascotDidStartSpeaking() {
        sessionManager.setMascotSpeaking(true)
        timerManager.pause()
        hintManager.cancelIdle()
        hintManager.dismissHint(isMicPressed: false)
    }

    func mascotDidFinishSpeaking() {
        sessionManager.setMascotSpeaking(false)
        timerManager.resume()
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
