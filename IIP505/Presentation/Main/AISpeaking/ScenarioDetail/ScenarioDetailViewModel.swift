import Observation
import Foundation
import OSLog

enum ScenarioDetailSheet: Identifiable {
    case wordDetail(LessonVocabulary)
    case phraseDetail(LessonPhrase)

    var id: String {
        switch self {
        case .wordDetail(let word): return word.id
        case .phraseDetail(let phrase): return phrase.id
        }
    }
}

enum ScenarioStep {
    case situation
    case mission
    case quickLook
    case summary
}

@MainActor
@Observable
final class ScenarioDetailViewModel: BaseViewModel {

    private(set) var lessonId: String
    private(set) var source: ConversationSource
    private(set) var state: ViewState<LessonDetail> = .idle
    private(set) var step: ScenarioStep = .situation
    private(set) var isStartingLesson: Bool = false
    /// Có giá trị khi lesson đã học xong nhưng chưa chấm điểm (`pendingScore == true`):
    /// View sẽ redirect thẳng sang màn chấm điểm thay vì hiển thị scenario.
    private(set) var pendingScoreConversationId: String?
    private(set) var activeSheet: ScenarioDetailSheet?
    private(set) var autoStartCountdown: Int?

    private let getLessonDetailUseCase: GetLessonDetailUseCase
    let audioPlayer: AudioPlayer
    private(set) var isSpeaking: Bool = false
    private(set) var currentSpeakingText: String = ""

    private static let quickLookPrompt =
        "Almost ready! Want a quick look at this lesson's words and phrases first?"
    private static let summaryPrompt =
        "Good call! Here are your words and phrases today:"

    /// Spoken/displayed UI prompt for the step, or `nil` if the step plays
    /// lesson-content audio instead. The View renders the same string, so
    /// the on-screen text and the mascot's speech can't drift apart.
    func prompt(for step: ScenarioStep) -> String? {
        switch step {
        case .situation, .mission: return nil
        case .quickLook:           return Self.quickLookPrompt
        case .summary:             return Self.summaryPrompt
        }
    }
    private let idleThreshold: Int = 5       // seconds of inactivity before countdown appears
    private let autoStartDuration: Int = 5   // countdown length once idle is detected
    private var lastInteractionTime: Date = .distantPast
    private var countdownTask: Task<Void, Never>?
    private var playTask: Task<Void, Never>?

    var detail: LessonDetail? {
        if case .loaded(let d) = state { return d }
        return nil
    }

    init(
        id: String,
        source: ConversationSource = .lp,
        getLessonDetailUseCase: GetLessonDetailUseCase,
        audioPlayer: AudioPlayer
    ) {
        self.lessonId = id
        self.source = source
        self.getLessonDetailUseCase = getLessonDetailUseCase
        self.audioPlayer = audioPlayer
    }

    func loadDetail() async {
        state = .loading
        do {
            let detail = try await getLessonDetailUseCase.execute(
                .init(id: lessonId, source: source)
            )
            // Đã học xong nhưng chưa chấm điểm → không hiển thị/phát audio scenario, giữ
            // spinner và để View redirect sang màn chấm điểm với pendingScoreConversationId.
            if detail.pendingScore {
                if let convId = detail.pendingScoreConversationId {
                    pendingScoreConversationId = convId
                    return
                }
                AppLogger.app.warning("pendingScore=true nhưng pendingScoreConversationId=nil cho lesson \(self.lessonId) — mở scenario bình thường")
            }
            state = .loaded(detail)
            playSectionAudio(for: step, detail: detail)
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func continueButtonTapped() {
        switch step {
        case .situation:
            step = .mission
        case .mission:
            step = .quickLook
        case .quickLook:
            step = .summary
            // Countdown is kicked off by playSectionAudio's onFinished
            // callback once the summary prompt has finished speaking, so
            // the user hears the whole "Good call! …" line before the
            // auto-start timer begins ticking.
        case .summary:
            beginStartingLesson()
            return
        }
        if let detail {
            playSectionAudio(for: step, detail: detail)
        }
    }

    func beginStartingLesson() {
        cancelAutoStart()
        stopAudio()
        isStartingLesson = true
    }

    func playWordAudio(_ word: LessonVocabulary) {
        playAudio(urlString: word.audioUrl, fallbackText: word.display)
    }

    func playPhraseAudio(_ phrase: LessonPhrase) {
        playAudio(urlString: phrase.audioUrl, fallbackText: phrase.text)
    }

    func showWordDetail(_ word: LessonVocabulary) {
        cancelAutoStart()
        activeSheet = .wordDetail(word)
        playWordAudio(word)
    }

    func showPhraseDetail(_ phrase: LessonPhrase) {
        cancelAutoStart()
        activeSheet = .phraseDetail(phrase)
        playPhraseAudio(phrase)
    }

    func dismissSheet() {
        activeSheet = nil
        stopAudio()
        if step == .summary, !isStartingLesson {
            startAutoStartCountdown()
        }
    }

    func onScreenDisappear() {
        cancelAutoStart()
        stopAudio()
    }

    func onAppBackgrounded() {
        stopAudio()
    }

    func onAppForegrounded() {
        guard !isStartingLesson, let detail else { return }
        playSectionAudio(for: step, detail: detail)
    }

    private func audioSource(urlString: String?, fallbackText: String) -> AudioSource? {
        if let urlString,
           let url = URL(string: urlString),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            return .remote(url)
        }
        guard !fallbackText.isEmpty else { return nil }
        return .tts(fallbackText)
    }

    private func playAudio(
        urlString: String?,
        fallbackText: String,
        onFinished: (() -> Void)? = nil
    ) {
        guard let source = audioSource(urlString: urlString, fallbackText: fallbackText) else {
            stopAudio()
            // Caller still gets notified so any "do X after speech" follow-up
            // (e.g. the summary countdown) fires instead of stalling forever.
            onFinished?()
            return
        }

        playTask?.cancel()
        audioPlayer.stop()
        currentSpeakingText = fallbackText
        isSpeaking = true
        playTask = Task { [weak self, audioPlayer] in
            do {
                try await audioPlayer.play(source)
                self?.isSpeaking = false
                self?.currentSpeakingText = ""
                onFinished?()
            } catch is CancellationError {
                // superseded by a newer play call — the newer call owns its
                // own onFinished, so we deliberately don't fire ours.
            } catch {
                self?.isSpeaking = false
                AppLogger.app.error("Failed to play scenario audio: \(error.localizedDescription, privacy: .public)")
                onFinished?()
            }
        }
    }

    private func playSectionAudio(for step: ScenarioStep, detail: LessonDetail) {
        switch step {
        case .situation:
            playAudio(
                urlString: detail.introAudioUrl,
                fallbackText: detail.intro ?? detail.scenario.description ?? ""
            )
        case .mission:
            playSequentialAudio(detail.missions.map { ($0.introAudioUrl, $0.title) })
        case .quickLook:
            playAudio(urlString: nil, fallbackText: prompt(for: .quickLook) ?? "")
        case .summary:
            playAudio(
                urlString: nil,
                fallbackText: prompt(for: .summary) ?? ""
            ) { [weak self] in
                self?.startAutoStartCountdown()
            }
        }
    }

    private func playSequentialAudio(_ items: [(urlString: String?, fallbackText: String)]) {
        let validPairs: [(String, AudioSource)] = items.compactMap { item in
            guard let src = audioSource(urlString: item.urlString, fallbackText: item.fallbackText)
            else { return nil }
            return (item.fallbackText, src)
        }
        guard !validPairs.isEmpty else { stopAudio(); return }

        playTask?.cancel()
        audioPlayer.stop()
        currentSpeakingText = validPairs[0].0
        isSpeaking = true
        playTask = Task { [weak self, audioPlayer] in
            for (text, source) in validPairs {
                if Task.isCancelled { return }
                self?.currentSpeakingText = text
                do {
                    try await audioPlayer.play(source)
                } catch is CancellationError {
                    return
                } catch {
                    AppLogger.app.error("Failed to play scenario audio: \(error.localizedDescription, privacy: .public)")
                }
            }
            self?.isSpeaking = false
            self?.currentSpeakingText = ""
        }
    }

    private func stopAudio() {
        playTask?.cancel()
        playTask = nil
        audioPlayer.stop()
        isSpeaking = false
        currentSpeakingText = ""
    }

    func resetIdleTimer() {
        guard step == .summary, !isStartingLesson, activeSheet == nil else { return }
        lastInteractionTime = Date()
    }

    private func startAutoStartCountdown() {
        countdownTask?.cancel()
        lastInteractionTime = Date()
        autoStartCountdown = nil
        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, !Task.isCancelled else { return }
                let elapsed = Int(Date().timeIntervalSince(self.lastInteractionTime))
                if elapsed < self.idleThreshold {
                    // still in the idle-wait phase — hide the countdown
                    self.autoStartCountdown = nil
                } else {
                    // idle threshold crossed — run the visible countdown
                    let remaining = max(0, self.autoStartDuration - (elapsed - self.idleThreshold))
                    if remaining > 0 {
                        self.autoStartCountdown = remaining
                    } else {
                        self.autoStartCountdown = nil
                        self.beginStartingLesson()
                        return
                    }
                }
            }
        }
    }

    private func cancelAutoStart() {
        countdownTask?.cancel()
        countdownTask = nil
        autoStartCountdown = nil
    }
}
