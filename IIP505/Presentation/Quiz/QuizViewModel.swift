//
//  QuizViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import Foundation
import Observation
import OSLog

public enum QuizAnswerState: Sendable, Equatable {
    case none
    case correct
    case incorrect
}

@MainActor
@Observable
final class QuizViewModel: BaseViewModel {
    private(set) var questions: [Quiz]
    private(set) var currentIndex: Int = 0
    private(set) var selectedOptionId: Int?
    private(set) var answerState: QuizAnswerState = .none
    private(set) var remainingSeconds: Int
    private(set) var isShowDot: Bool

    private let introAudio: AudioSource?
    private let audioPlayer: any AudioPlayer

    private var timerTask: Task<Void, Never>?
    private var advanceTask: Task<Void, Never>?
    private var introTask: Task<Void, Never>?

    private(set) var isHoldingMic: Bool = false

    private let autoAdvanceDelaySeconds: UInt64 = 3

    init(questions: [Quiz], introAudio: AudioSource?, audioPlayer: any AudioPlayer) {
        self.questions = questions
        self.remainingSeconds = questions.first?.timeLimitSeconds ?? 0
        self.isShowDot = false
        self.introAudio = introAudio
        self.audioPlayer = audioPlayer
    }

    var currentQuestion: Quiz? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    var totalQuestions: Int { questions.count }

    var formattedTime: String {
        TimeFormatter.mmSS(seconds: remainingSeconds)
    }

    var timeProgress: Double {
        guard let question = currentQuestion, question.timeLimitSeconds > 0 else { return 1.0 }
        return Double(remainingSeconds) / Double(question.timeLimitSeconds)
    }
    
    func micPressDown() {
        guard !isHoldingMic else { return }
        isHoldingMic = true
    }

    func micPressUp() {
        guard isHoldingMic else { return }
        isHoldingMic = false
    }

    func start() {
        introTask?.cancel()
        introTask = Task { [weak self] in
            guard let self else { return }
            if let source = self.introAudio {
                do {
                    try await self.audioPlayer.play(source)
                } catch {
                    AppLogger.ui.error("Intro audio failed: \(String(describing: error))")
                }
            }
            guard !Task.isCancelled else { return }
            self.isShowDot = true
            self.startTimer()
        }
    }

    func stop() {
        introTask?.cancel()
        introTask = nil
        audioPlayer.stop()
        stopTimer()
    }

    func startTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self else { return }
                if self.remainingSeconds > 0 && self.answerState == .none {
                    self.remainingSeconds -= 1
                }
            }
        }
    }

    func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
        advanceTask?.cancel()
        advanceTask = nil
    }

    func selectOption(_ optionId: Int) {
        guard answerState == .none, let question = currentQuestion else { return }
        selectedOptionId = optionId
        answerState = (optionId == question.correctOptionId) ? .correct : .incorrect
        scheduleAutoAdvance()
    }

    func goToNext() {
        advanceTask?.cancel()
        advanceTask = nil
        guard currentIndex + 1 < questions.count else { return }
        currentIndex += 1
        selectedOptionId = nil
        answerState = .none
        remainingSeconds = currentQuestion?.timeLimitSeconds ?? 0
    }

    private func scheduleAutoAdvance() {
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: self.autoAdvanceDelaySeconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self.goToNext()
        }
    }
}
