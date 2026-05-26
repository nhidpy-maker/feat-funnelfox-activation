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
    private(set) var state: ViewState<LessonDetail> = .idle
    private(set) var step: ScenarioStep = .situation
    private(set) var isStartingLesson: Bool = false
    private(set) var activeSheet: ScenarioDetailSheet?
    private(set) var autoStartCountdown: Int?

    private let getLessonDetailUseCase: GetLessonDetailUseCase
    private let audioPlayer: AudioPlayer
    private let autoStartDuration: Int = 5
    private var countdownTask: Task<Void, Never>?
    private var playTask: Task<Void, Never>?

    var detail: LessonDetail? {
        if case .loaded(let d) = state { return d }
        return nil
    }

    init(
        id: String,
        getLessonDetailUseCase: GetLessonDetailUseCase,
        audioPlayer: AudioPlayer
    ) {
        self.lessonId = id
        self.getLessonDetailUseCase = getLessonDetailUseCase
        self.audioPlayer = audioPlayer
    }

    func loadDetail() async {
        state = .loading
        do {
            let detail = try await getLessonDetailUseCase.execute(lessonId)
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
            startAutoStartCountdown()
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

    private func playAudio(urlString: String?, fallbackText: String) {
        guard let source = audioSource(urlString: urlString, fallbackText: fallbackText) else {
            stopAudio()
            return
        }

        playTask?.cancel()
        audioPlayer.stop()
        playTask = Task { [audioPlayer] in
            do {
                try await audioPlayer.play(source)
            } catch is CancellationError {
                // ignore: superseded by a newer playback
            } catch {
                AppLogger.app.error("Failed to play scenario audio: \(error.localizedDescription, privacy: .public)")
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
        case .quickLook, .summary:
            stopAudio()
        }
    }

    private func playSequentialAudio(_ items: [(urlString: String?, fallbackText: String)]) {
        let sources = items.compactMap { audioSource(urlString: $0.urlString, fallbackText: $0.fallbackText) }
        guard !sources.isEmpty else {
            stopAudio()
            return
        }

        playTask?.cancel()
        audioPlayer.stop()
        playTask = Task { [audioPlayer] in
            for source in sources {
                if Task.isCancelled { return }
                do {
                    try await audioPlayer.play(source)
                } catch is CancellationError {
                    return
                } catch {
                    AppLogger.app.error("Failed to play scenario audio: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    private func stopAudio() {
        playTask?.cancel()
        playTask = nil
        audioPlayer.stop()
    }

    private func startAutoStartCountdown() {
        countdownTask?.cancel()
        autoStartCountdown = autoStartDuration
        let total = autoStartDuration
        countdownTask = Task { [weak self] in
            for tick in 1...total {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }
                let remaining = total - tick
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

    private func cancelAutoStart() {
        countdownTask?.cancel()
        countdownTask = nil
        autoStartCountdown = nil
    }
}
