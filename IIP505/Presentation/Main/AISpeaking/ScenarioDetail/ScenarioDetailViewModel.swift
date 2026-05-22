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

    private let getLessonDetailUseCase: GetLessonDetailUseCase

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
        case .quickLook: step = .summary
        case .summary: beginStartingLesson()
        }
    }

    func beginStartingLesson() {
        isStartingLesson = true
    }

    func showWordDetail(_ word: LessonVocabulary) {
        activeSheet = .wordDetail(word)
    }

    func showPhraseDetail(_ phrase: LessonPhrase) {
        activeSheet = .phraseDetail(phrase)
    }

    func dismissSheet() {
        activeSheet = nil
    }
}
