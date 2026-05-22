import Observation
import Foundation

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
    private let autoStartDuration: Int = 5
    private var countdownTask: Task<Void, Never>?

    var detail: LessonDetail? {
        if case .loaded(let d) = state { return d }
        return nil
    }

    init(id: String, getLessonDetailUseCase: GetLessonDetailUseCase) {
        self.lessonId = id
        self.getLessonDetailUseCase = getLessonDetailUseCase
    }

    func loadDetail() async {
        state = .loading
        do {
            let detail = try await getLessonDetailUseCase.execute(lessonId)
            state = .loaded(detail)
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func continueButtonTapped() {
        switch step {
        case .situation: step = .mission
        case .mission: step = .quickLook
        case .quickLook:
            step = .summary
            startAutoStartCountdown()
        case .summary: beginStartingLesson()
        }
    }

    func beginStartingLesson() {
        cancelAutoStart()
        isStartingLesson = true
    }

    func showWordDetail(_ word: LessonVocabulary) {
        cancelAutoStart()
        activeSheet = .wordDetail(word)
    }

    func showPhraseDetail(_ phrase: LessonPhrase) {
        cancelAutoStart()
        activeSheet = .phraseDetail(phrase)
    }

    func dismissSheet() {
        activeSheet = nil
        if step == .summary, !isStartingLesson {
            startAutoStartCountdown()
        }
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
