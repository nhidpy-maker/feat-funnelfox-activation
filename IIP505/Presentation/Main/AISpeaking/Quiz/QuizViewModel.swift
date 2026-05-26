//
//  QuizViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

import AVFoundation
import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class QuizViewModel: BaseViewModel {

    // MARK: - Phase
    // Thay thế LoadState + hasStarted + isFinished bằng một nguồn trạng thái duy nhất.

    enum QuizPhase: Equatable {
        case idle           // Chưa bắt đầu fetch
        case loading        // Đang fetch list hoặc detail
        case question       // Câu hỏi đang hiển thị, chờ trả lời
        case failed(String) // Lỗi xảy ra
        case finished       // Tất cả quiz đã hoàn thành
    }

    // MARK: - Exposed state

    private(set) var phase: QuizPhase = .idle
    private(set) var quizIds: [String] = []
    private(set) var currentQuestion: LessonQuestion?
    private(set) var currentIndex: Int = 0
    private(set) var selectedOptionIndex: Int?
    private(set) var answerState: QuizAnswerState = .none
    private(set) var lastEvaluation: QuizEvaluation?
    private(set) var remainingSeconds: Int = 0
    private(set) var hasFinishedQuestionAudio: Bool = false
    private(set) var isHoldingMic: Bool = false
    private(set) var isReadingQuestion: Bool = false
    private(set) var currentSpokenPrompt: String?

    // MARK: - Dependencies

    private let conversationId: String
    private let getQuizListUseCase: GetQuizListUseCase
    private let getQuizDetailUseCase: GetQuizDetailUseCase
    private let evaluateQuizUseCase: EvaluateQuizUseCase
    private let audioPlayer: any AudioPlayer

    // MARK: - Tasks

    private var questionAudioTask: Task<Void, Never>?
    private var loadTask: Task<Void, Never>?
    private var submitTask: Task<Void, Never>?
    private var advanceTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?

    private let autoAdvanceDelaySeconds: UInt64 = 3

    private let speechSynthesizer = AVSpeechSynthesizer()
    private let speechDelegate = QuestionSpeechDelegate()

    // MARK: - Init

    init(
        conversationId: String,
        getQuizListUseCase: GetQuizListUseCase,
        getQuizDetailUseCase: GetQuizDetailUseCase,
        evaluateQuizUseCase: EvaluateQuizUseCase,
        audioPlayer: any AudioPlayer
    ) {
        self.conversationId = conversationId
        self.getQuizListUseCase = getQuizListUseCase
        self.getQuizDetailUseCase = getQuizDetailUseCase
        self.evaluateQuizUseCase = evaluateQuizUseCase
        self.audioPlayer = audioPlayer
        self.speechSynthesizer.delegate = self.speechDelegate
        self.speechDelegate.onFinish = { [weak self] in
            guard let self else { return }
            self.isReadingQuestion = false
            self.hasFinishedQuestionAudio = true
        }
    }

    // MARK: - Computed (logic only — formatting thuộc về View)

    var totalQuestions: Int { quizIds.count }

    var timeProgress: Double {
        guard let total = currentQuestion?.quizTime, total > 0 else { return 1.0 }
        return Double(remainingSeconds) / Double(total)
    }

    /// Options array for an MCQ question. Empty for other types.
    var currentMCQOptions: [String] {
        guard case .mcq(let options, _) = currentQuestion?.payload else { return [] }
        return options
    }

    /// Text of the correct option, used when revealing the answer.
    var correctAnswerText: String? {
        guard case .mcq(let options, let correctIndex) = currentQuestion?.payload,
              options.indices.contains(correctIndex)
        else { return nil }
        return options[correctIndex]
    }

    // MARK: - Public interface

    func start() {
        loadQuizzes()
    }

    func stop() {
        questionAudioTask?.cancel(); questionAudioTask = nil
        loadTask?.cancel(); loadTask = nil
        submitTask?.cancel(); submitTask = nil
        advanceTask?.cancel(); advanceTask = nil
        audioPlayer.stop()
        stopLocalTTS()
        stopTimer()
    }

    func micPressDown() {
        guard !isHoldingMic else { return }
        isHoldingMic = true
    }

    func micPressUp() {
        guard isHoldingMic else { return }
        isHoldingMic = false
        submitMicAnswer()
    }

    func selectOption(_ index: Int) {
        guard answerState == .none,
              let question = currentQuestion,
              case .mcq(_, let correctIndex) = question.payload
        else { return }
        selectedOptionIndex = index
        stopTimer()
        questionAudioTask?.cancel(); questionAudioTask = nil
        audioPlayer.stop()
        stopLocalTTS()

        // MCQ: chấm UI ngay từ payload.correctIndex (quizDetail đã trả về).
        answerState = (index == correctIndex) ? .correct : .incorrect
        scheduleAdvanceOrFinish()

        // Vẫn record câu trả lời lên BE (fire-and-forget).
        recordAnswerToServer(.mcq(index: index), for: question)
    }

    func replayQuestionAudio() {
        playCurrentQuestionAudio()
    }

    // MARK: - Private: loading

    private func loadQuizzes() {
        loadTask?.cancel()
        phase = .loading
        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let list = try await self.getQuizListUseCase.execute(self.conversationId)
                guard !Task.isCancelled else { return }
                let ids = list.map(\.id)
                self.quizIds = ids
                if ids.isEmpty {
                    // Server không gửi quiz nào — coi như xong.
                    self.phase = .finished
                    return
                }
                self.loadDetail(at: 0)
            } catch {
                guard !Task.isCancelled else { return }
                AppLogger.network.error("quizList failed: \(String(describing: error))")
                self.phase = .failed(error.localizedDescription)
            }
        }
    }

    private func loadDetail(at index: Int) {
        guard quizIds.indices.contains(index) else { return }
        currentIndex = index
        selectedOptionIndex = nil
        answerState = .none
        lastEvaluation = nil
        hasFinishedQuestionAudio = false
        currentQuestion = nil
        stopTimer()
        phase = .loading

        let quizId = quizIds[index]
        loadTask?.cancel()
        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let detail = try await self.getQuizDetailUseCase.execute(
                    .init(conversationId: self.conversationId, quizId: quizId)
                )
                guard !Task.isCancelled else { return }
                self.currentQuestion = detail
                self.remainingSeconds = detail.quizTime ?? 0
                self.phase = .question
                self.logQuestionAnswer(detail)
                self.startTimer()
                self.playCurrentQuestionAudio()
            } catch {
                guard !Task.isCancelled else { return }
                AppLogger.network.error("quizDetail failed: \(String(describing: error))")
                self.phase = .failed(error.localizedDescription)
            }
        }
    }

    // MARK: - Private: answer submission

    private func submitMicAnswer() {
        guard let question = currentQuestion, answerState == .none else { return }
        let answer: QuizAnswer
        switch question.type {
        case .readAloud:
            // TODO: hook STT để gửi transcript thật thay vì chuỗi rỗng.
            answer = .readAloud(text: "")
        case .sentenceBuild:
            // TODO: hook UI ghép từ để gửi câu thật.
            answer = .sentenceBuild(sentence: "")
        case .mcq:
            return
        }
        submitTask?.cancel()
        submitTask = Task { @MainActor [weak self] in
            await self?.submitFreeTextAnswer(answer, for: question)
        }
    }

    /// Free-text (READ_ALOUD / SENTENCE_BUILD): client không có ground truth nên phải đợi BE chấm.
    private func submitFreeTextAnswer(_ answer: QuizAnswer, for question: LessonQuestion) async {
        stopTimer()
        questionAudioTask?.cancel(); questionAudioTask = nil
        audioPlayer.stop()
        stopLocalTTS()
        AppLogger.network.info(
            "quizEval → quizId=\(question.id) type=\(question.type.rawValue) answer=\(String(describing: answer))"
        )
        do {
            let evaluation = try await evaluateQuizUseCase.execute(
                .init(
                    conversationId: conversationId,
                    quizId: question.id,
                    answer: answer
                )
            )
            guard !Task.isCancelled else { return }
            AppLogger.network.info(
                "quizEval ← score=\(evaluation.score) feedback=\(evaluation.feedback ?? "-") completed=\(evaluation.quizCompleted)/\(evaluation.quizTotal) allDone=\(evaluation.allQuizCompleted)"
            )
            lastEvaluation = evaluation
            answerState = evaluation.score >= 0.5 ? .correct : .incorrect
            if evaluation.allQuizCompleted {
                scheduleFinish()
                return
            }
        } catch QuizEvaluationError.alreadyAnswered {
            guard !Task.isCancelled else { return }
            // Không có ground truth local → mặc định coi như sai, BE sẽ trả kết quả thật ở score endpoint.
            AppLogger.network.info(
                "quizEval already answered server-side for \(question.id) (free-text — no local fallback)"
            )
            answerState = .incorrect
        } catch {
            guard !Task.isCancelled else { return }
            AppLogger.network.error(
                "quizEval threw: \(String(reflecting: error))"
            )
            answerState = .incorrect
        }
        scheduleAdvanceOrFinish()
    }

    /// Fire-and-forget: gửi câu trả lời lên BE để record. UI đã chấm local từ trước.
    private func recordAnswerToServer(_ answer: QuizAnswer, for question: LessonQuestion) {
        submitTask?.cancel()
        submitTask = Task { @MainActor [weak self] in
            guard let self else { return }
            AppLogger.network.info(
                "quizEval → quizId=\(question.id) type=\(question.type.rawValue) answer=\(String(describing: answer)) (fire-and-forget)"
            )
            do {
                let evaluation = try await self.evaluateQuizUseCase.execute(
                    .init(conversationId: self.conversationId, quizId: question.id, answer: answer)
                )
                AppLogger.network.info(
                    "quizEval ← score=\(evaluation.score) feedback=\(evaluation.feedback ?? "-") completed=\(evaluation.quizCompleted)/\(evaluation.quizTotal) allDone=\(evaluation.allQuizCompleted)"
                )
                self.lastEvaluation = evaluation
                if evaluation.allQuizCompleted {
                    self.scheduleFinish()
                }
            } catch QuizEvaluationError.alreadyAnswered {
                AppLogger.network.info(
                    "quizEval already answered server-side for \(question.id) — UI graded locally"
                )
            } catch {
                AppLogger.network.error(
                    "quizEval (record) threw: \(String(reflecting: error))"
                )
            }
        }
    }

    // MARK: - Private: timer

    private func startTimer() {
        timerTask?.cancel()
        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, !Task.isCancelled else { return }
                guard self.answerState == .none, self.remainingSeconds > 0 else { continue }
                self.remainingSeconds -= 1
                if self.remainingSeconds == 0 {
                    self.handleTimeout()
                }
            }
        }
    }

    private func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func handleTimeout() {
        guard answerState == .none, let question = currentQuestion else { return }
        questionAudioTask?.cancel(); questionAudioTask = nil
        audioPlayer.stop()
        stopLocalTTS()
        switch question.type {
        case .mcq:
            // Hết giờ MCQ: coi như sai (không có lựa chọn) + record sentinel để BE biết.
            selectedOptionIndex = nil
            answerState = .incorrect
            scheduleAdvanceOrFinish()
            recordAnswerToServer(.mcq(index: -1), for: question)
        case .readAloud:
            submitTask?.cancel()
            submitTask = Task { @MainActor [weak self] in
                await self?.submitFreeTextAnswer(.readAloud(text: ""), for: question)
            }
        case .sentenceBuild:
            submitTask?.cancel()
            submitTask = Task { @MainActor [weak self] in
                await self?.submitFreeTextAnswer(.sentenceBuild(sentence: ""), for: question)
            }
        }
    }

    // MARK: - Private: audio

    private func playCurrentQuestionAudio() {
        questionAudioTask?.cancel()
        questionAudioTask = nil
        hasFinishedQuestionAudio = false

        // Local TTS đọc prompt — chờ SDK ship audio URL thì swap sang audioPlayer.play(...).
        guard let prompt = currentQuestion?.prompt, !prompt.isEmpty else {
            isReadingQuestion = false
            currentSpokenPrompt = nil
            return
        }
        speakWithLocalTTS(prompt)
    }

    private func speakWithLocalTTS(_ text: String) {
        speechSynthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        currentSpokenPrompt = text
        isReadingQuestion = true
        speechSynthesizer.speak(utterance)
    }

    private func stopLocalTTS() {
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
        isReadingQuestion = false
    }

    // MARK: - Private: navigation

    private func scheduleAdvanceOrFinish() {
        if currentIndex + 1 >= quizIds.count {
            scheduleFinish()
        } else {
            scheduleAutoAdvance()
        }
    }

    private func scheduleAutoAdvance() {
        advanceTask?.cancel()
        advanceTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: self.autoAdvanceDelaySeconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self.loadDetail(at: self.currentIndex + 1)
        }
    }

    private func scheduleFinish() {
        advanceTask?.cancel()
        advanceTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: self.autoAdvanceDelaySeconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self.phase = .finished
        }
    }

    // MARK: - Private: logging

    private func logQuestionAnswer(_ question: LessonQuestion) {
        switch question.payload {
        case .mcq(let options, let correctIndex):
            let correctText = options.indices.contains(correctIndex) ? options[correctIndex] : "<out of range>"
            AppLogger.ui.info(
                "quizDetail loaded → quizId=\(question.id) type=MCQ correctIndex=\(correctIndex) correctText=\"\(correctText)\" options=\(options)"
            )
        case .readAloud(let promptDisplay):
            AppLogger.ui.info(
                "quizDetail loaded → quizId=\(question.id) type=READ_ALOUD promptDisplay=\"\(promptDisplay)\""
            )
        case .sentenceBuild(let wordsGiven, let examples):
            AppLogger.ui.info(
                "quizDetail loaded → quizId=\(question.id) type=SENTENCE_BUILD wordsGiven=\(wordsGiven) examples=\(examples)"
            )
        }
    }
}

private final class QuestionSpeechDelegate: NSObject, AVSpeechSynthesizerDelegate {
    var onFinish: (@MainActor () -> Void)?

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in onFinish?() }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in onFinish?() }
    }
}
