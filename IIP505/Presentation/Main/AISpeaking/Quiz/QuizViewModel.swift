//
//  QuizViewModel.swift
//  IIP505
//
//  Created by Tran Anh Quan on 13-05-2026.
//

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
        case intro          // Quiz Start — mascot đọc intro trước khi vào Q1 (QUIZ-01/02)
        case loading        // Đang fetch list hoặc detail
        case question       // Câu hỏi đang hiển thị, chờ trả lời
        case failed(String) // Lỗi xảy ra
        case finished       // Tất cả quiz đã hoàn thành
    }

    /// Text mascot đọc ở màn Quiz Start (chuyển tiếp từ roleplay sang quiz). Gom hằng số để dễ đổi.
    static let introText = "That's a wrap on the roleplay! Now let's see how you did."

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
    private(set) var currentSpokenPrompt: String?

    /// Đang đọc câu hỏi — phản chiếu trực tiếp trạng thái phát của audio controller.
    var isReadingQuestion: Bool { questionAudio.isPlaying }

    /// Đang giữ mic ghi âm — phản chiếu trạng thái của RecordingManager.
    var isHoldingMic: Bool { recording.isRecording }

    /// Transcript live khi user đang nói (READ_ALOUD / SENTENCE_BUILD).
    var liveTranscript: String { recording.liveTranscript }

    /// Hiển thị nhãn "Hold to talk" cho tới khi user đã quen thao tác giữ mic.
    var showMicLabel: Bool { recording.showMicLabel }

    // MARK: - Dependencies

    private let conversationId: String
    private let getQuizListUseCase: GetQuizListUseCase
    private let getQuizDetailUseCase: GetQuizDetailUseCase
    private let evaluateQuizUseCase: EvaluateQuizUseCase
    private let questionAudio: AudioPlaybackController
    private let recording: RecordingManager

    // MARK: - Tasks

    private var loadTask: Task<Void, Never>?
    private var submitTask: Task<Void, Never>?
    private var advanceTask: Task<Void, Never>?
    private var introTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?
    private var permissionTask: Task<Void, Never>?

    private let autoAdvanceDelaySeconds: UInt64 = 3

    // MARK: - Init

    init(
        conversationId: String,
        getQuizListUseCase: GetQuizListUseCase,
        getQuizDetailUseCase: GetQuizDetailUseCase,
        evaluateQuizUseCase: EvaluateQuizUseCase,
        audioPlayer: any AudioPlayer,
        recordingUseCase: any RecordingUseCase
    ) {
        self.conversationId = conversationId
        self.getQuizListUseCase = getQuizListUseCase
        self.getQuizDetailUseCase = getQuizDetailUseCase
        self.evaluateQuizUseCase = evaluateQuizUseCase
        self.questionAudio = AudioPlaybackController(player: audioPlayer)
        self.recording = RecordingManager(recordingUseCase: recordingUseCase)

        // Free-text: transcript thật đến từ STT (không còn gửi chuỗi rỗng).
        recording.onRecordingFinished = { [weak self] transcript, _ in
            self?.submitFreeText(transcript)
        }
        // ASR không nhận ra gì → vẫn gửi rỗng để BE chấm và flow tiếp tục.
        recording.onSpeechNotRecognized = { [weak self] in
            self?.submitFreeText("")
        }
        // Giữ quá ngắn → bỏ qua, giữ answerState = .none cho user thử lại.
        recording.onRecordingTooShort = {}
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

    /// Câu cần đọc cho READ_ALOUD (`question.prompt` = null với loại này).
    var readAloudTarget: String? {
        guard case .readAloud(let promptDisplay) = currentQuestion?.payload else { return nil }
        return promptDisplay
    }

    /// Các từ gợi ý cho SENTENCE_BUILD (hiển thị ở header).
    var sentenceBuildWords: [String] {
        guard case .sentenceBuild(let wordsGiven, _) = currentQuestion?.payload else { return [] }
        return wordsGiven
    }

    // MARK: - Public interface

    func start() {
        // Idempotent: chỉ chạy intro một lần (tránh replay khi view re-appear).
        guard phase == .idle else { return }
        permissionTask?.cancel()
        permissionTask = Task { await recording.requestPermission() }
        playIntro()
    }

    func stop() {
        loadTask?.cancel(); loadTask = nil
        submitTask?.cancel(); submitTask = nil
        advanceTask?.cancel(); advanceTask = nil
        introTask?.cancel(); introTask = nil
        permissionTask?.cancel(); permissionTask = nil
        stopQuestionAudio()
        recording.cancelAndStop()
        stopTimer()
    }

    func micPressDown() {
        guard answerState == .none, !isHoldingMic else { return }
        // Barge-in: đọc trạng thái TTS TRƯỚC khi stop (sau stop isReadingQuestion = false).
        let wasReadingQuestion = isReadingQuestion
        stopQuestionAudio()
        recording.holdMic(isTTSPLaying: wasReadingQuestion)
    }

    func micPressUp() {
        guard isHoldingMic else { return }
        recording.releaseMic()
    }

    func selectOption(_ index: Int) {
        guard answerState == .none,
              let question = currentQuestion,
              case .mcq(_, let correctIndex) = question.payload
        else { return }
        selectedOptionIndex = index
        stopTimer()
        stopQuestionAudio()

        // MCQ: chấm UI ngay từ payload.correctIndex (quizDetail đã trả về).
        answerState = (index == correctIndex) ? .correct : .incorrect
        scheduleAdvanceOrFinish()

        // Vẫn record câu trả lời lên BE (fire-and-forget).
        recordAnswerToServer(.mcq(index: index), for: question)
    }

    func replayQuestionAudio() {
        playCurrentQuestionAudio()
    }

    // MARK: - Private: intro (QUIZ-01/02 — Quiz Start)

    /// Mascot đọc intro ở màn Quiz Start; đọc xong tự sang Q1 sau 0.5s (theo prototype).
    /// `onFinish` luôn được gọi khi phát xong (kể cả TTS lỗi) → không kẹt ở intro.
    private func playIntro() {
        phase = .intro
        currentSpokenPrompt = Self.introText
        questionAudio.play(.tts(Self.introText)) { [weak self] in
            self?.scheduleBeginAfterIntro()
        }
    }

    private func scheduleBeginAfterIntro() {
        introTask?.cancel()
        introTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 500_000_000)   // 0.5s
            guard let self, !Task.isCancelled, self.phase == .intro else { return }
            self.loadQuizzes()
        }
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
                AppLogger.network.info("quizList loaded → count=\(ids.count) ids=\(ids)")
                if ids.isEmpty {
                    // Server không gửi quiz nào — coi như xong (skip thẳng sang Summary/chấm điểm).
                    AppLogger.network.error("quizList EMPTY → skip Quiz → finished. conversationId=\(self.conversationId)")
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
        recording.cancelAll()   // xoá transcript/ghi âm dở của câu trước, tránh hiện text cũ trên mic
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

    /// Free-text (READ_ALOUD / SENTENCE_BUILD): gửi transcript lên BE chấm.
    /// KHÁC MCQ — không tiết lộ đúng/sai (answerState = .submitted), chỉ hiện feedback AI trung tính.
    private func submitFreeText(_ text: String) {
        guard let question = currentQuestion, answerState == .none else { return }
        let answer: QuizAnswer
        switch question.type {
        case .readAloud:
            answer = .readAloud(text: text)
        case .sentenceBuild:
            answer = .sentenceBuild(sentence: text)
        case .mcq:
            return
        }

        stopTimer()
        stopQuestionAudio()
        // Đánh dấu đã gửi ngay để chặn submit lại / dừng timer (chưa lộ đúng sai).
        answerState = .submitted

        submitTask?.cancel()
        submitTask = Task { @MainActor [weak self] in
            guard let self else { return }
            AppLogger.network.info(
                "quizEval → quizId=\(question.id) type=\(question.type.rawValue) answer=\(String(describing: answer))"
            )
            do {
                let evaluation = try await self.evaluateQuizUseCase.execute(
                    .init(
                        conversationId: self.conversationId,
                        quizId: question.id,
                        answer: answer
                    )
                )
                guard !Task.isCancelled else { return }
                AppLogger.network.info(
                    "quizEval ← score=\(evaluation.score) feedback=\(evaluation.feedback ?? "-") completed=\(evaluation.quizCompleted)/\(evaluation.quizTotal) allDone=\(evaluation.allQuizCompleted)"
                )
                self.lastEvaluation = evaluation
                if evaluation.allQuizCompleted {
                    self.scheduleFinish()
                    return
                }
            } catch QuizEvaluationError.alreadyAnswered {
                guard !Task.isCancelled else { return }
                AppLogger.network.info(
                    "quizEval already answered server-side for \(question.id) (free-text)"
                )
            } catch {
                guard !Task.isCancelled else { return }
                AppLogger.network.error(
                    "quizEval threw: \(String(reflecting: error))"
                )
            }
            self.scheduleAdvanceOrFinish()
        }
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
        AppLogger.network.info("quiz TIMEOUT → quizId=\(question.id) type=\(question.type.rawValue) auto-submit")
        stopQuestionAudio()
        switch question.type {
        case .mcq:
            // Hết giờ MCQ: coi như sai (không có lựa chọn) + record sentinel để BE biết.
            selectedOptionIndex = nil
            answerState = .incorrect
            scheduleAdvanceOrFinish()
            recordAnswerToServer(.mcq(index: -1), for: question)
        case .readAloud, .sentenceBuild:
            // Hết giờ free-text: dừng hẳn ghi âm, gửi transcript hiện có (có thể rỗng) cho BE chấm.
            let transcript = recording.liveTranscript
                .trimmingCharacters(in: .whitespacesAndNewlines)
            recording.cancelAndStop()
            submitFreeText(transcript)
        }
    }

    // MARK: - Private: audio

    private func playCurrentQuestionAudio() {
        hasFinishedQuestionAudio = false

        // READ_ALOUD có prompt = null → đọc câu mẫu (promptDisplay) để user nghe trước.
        let textToSpeak = currentQuestion?.prompt ?? readAloudTarget
        // Đọc qua AudioSource.tts — khi SDK ship audio URL thì đổi sang .remote(url).
        guard let text = textToSpeak, !text.isEmpty else {
            currentSpokenPrompt = nil
            questionAudio.stop()
            return
        }
        currentSpokenPrompt = text
        questionAudio.play(.tts(text)) { [weak self] in
            self?.hasFinishedQuestionAudio = true
        }
    }

    /// Dừng phần đọc câu hỏi đang phát (gói cancel task + stop player + reset prompt).
    private func stopQuestionAudio() {
        questionAudio.stop()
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
