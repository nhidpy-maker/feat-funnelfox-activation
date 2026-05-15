import Observation
import Foundation
import os

// MARK: - Models

struct ScenarioDetail {
    let title: String
    let headerImage: String
    let situation: String
    let missions: [String]
    let wordsToPractice: [PracticeWord]
    let phrases: [PracticePhrase]
}

struct WordSynonym: Identifiable {
    let id = UUID()
    let english: String
    let vietnamese: String
}

struct WordExample: Identifiable {
    let id = UUID()
    let english: String
    let highlightedWord: String
    let vietnamese: String
    let highlightedVietnamese: String
}

struct PracticeWord: Identifiable {
    let id = UUID()
    let word: String
    let level: WordLevel
    let pronunciation: String
    let partOfSpeech: String
    let definition: String
    let synonyms: [WordSynonym]
    let examples: [WordExample]
}

enum WordLevel: String {
    case beginner = "bắt đầu"
    case intermediate = "trung bình"
    case advanced = "nâng cao"
}

struct PhraseExample: Identifiable {
    let id = UUID()
    let english: String
    let highlightedWord: String
    let vietnamese: String
    let highlightedVietnamese: String
}

struct PracticePhrase: Identifiable {
    let id = UUID()
    let english: String
    let highlightedParts: [String]
    let vietnamese: String
    let examples: [PhraseExample]
}

enum ScenarioDetailSheet: Identifiable {
    case wordDetail(PracticeWord)
    case phraseDetail(PracticePhrase)

    var id: UUID {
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

// MARK: - ViewModel

@MainActor
@Observable
final class ScenarioDetailViewModel: BaseViewModel {

    private(set) var id: String
    private(set) var scenario: ScenarioDetail
    private(set) var autoStartCountdown: Int = 5
    private(set) var isAutoStartEnabled: Bool = true
    private(set) var step: ScenarioStep = .situation

    private(set) var activeSheet: ScenarioDetailSheet?
    private(set) var showSheet: Bool = false

    private var countdownTimer: Timer?

    init(id: String) {
        self.id = id
        self.scenario = ScenarioDetail(
            title: "First Day at the Office",
            headerImage: "scenario_header",
            situation: "You're starting a new job at a tech company in Singapore. It's 9am, Monday. You're standing by the coffee machine when your colleague — Jamie, a product manager — walks over and introduces themselves. You've never met before.",
            missions: [
                "Introduce your name and your role",
                "Say one thing about where you're from or your background",
                "Ask Jamie at least one question back"
            ],
            wordsToPractice: [
                PracticeWord(
                    word: "share", level: .beginner,
                    pronunciation: "/ʃer/", partOfSpeech: "verb",
                    definition: "to have or use something at the same time as someone else",
                    synonyms: [
                        WordSynonym(english: "distribute", vietnamese: "phân phối"),
                        WordSynonym(english: "distribute", vietnamese: "phân phối"),
                        WordSynonym(english: "distribute", vietnamese: "phân phối")
                    ],
                    examples: [
                        WordExample(english: "She's very possessive about her toys and finds it hard to share", highlightedWord: "share", vietnamese: "Cô ấy rất keo kiệt về đồ chơi của mình và khó", highlightedVietnamese: "chia sẻ"),
                        WordExample(english: "She's very possessive about her toys and finds it hard to share", highlightedWord: "share", vietnamese: "Cô ấy rất keo kiệt về đồ chơi của mình và khó", highlightedVietnamese: "chia sẻ")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [
                        WordSynonym(english: "keep up", vietnamese: "theo kịp"),
                        WordSynonym(english: "reach", vietnamese: "đạt tới")
                    ],
                    examples: [
                        WordExample(english: "Let's catch up over coffee sometime", highlightedWord: "catch up", vietnamese: "Hãy", highlightedVietnamese: "gặp nhau"),
                        WordExample(english: "I need to catch up on my reading", highlightedWord: "catch up", vietnamese: "Tôi cần", highlightedVietnamese: "bắt kịp")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy", highlightedVietnamese: "gặp nhau")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy", highlightedVietnamese: "gặp nhau")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy", highlightedVietnamese: "gặp nhau")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy", highlightedVietnamese: "gặp nhau")
                    ]
                )
            ],
            phrases: [
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    examples: [
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là", highlightedVietnamese: "Minh"),
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là", highlightedVietnamese: "Minh")
                    ]
                ),
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    examples: [
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là", highlightedVietnamese: "Minh"),
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là", highlightedVietnamese: "Minh")
                    ]
                ),
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    examples: [
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là", highlightedVietnamese: "Minh"),
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là", highlightedVietnamese: "Minh")
                    ]
                )
            ]
        )
    }

    func startCountdown() {
        autoStartCountdown = 5
        isAutoStartEnabled = true
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self else {
                    timer.invalidate()
                    return
                }
                if self.autoStartCountdown > 0 {
                    self.autoStartCountdown -= 1
                } else {
                    timer.invalidate()
                    self.startConversation()
                }
            }
        }
    }

    func cancelAutoStart() {
        isAutoStartEnabled = false
        countdownTimer?.invalidate()
        countdownTimer = nil
    }

    func startConversation() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        // TODO: Navigate to conversation screen
        AppLogger.ui.info("Start conversation tapped for: \(self.scenario.title)")
    }

    func continueButtonTapped() {
        switch step {
        case .situation:
            step = .mission
        case .mission:
            step = .quickLook
        case .quickLook:
            step = .summary
        case .summary:
            startConversation()
        }
    }

    func showWordDetail(_ word: PracticeWord) {
        activeSheet = .wordDetail(word)
        showSheet = true
    }

    func showPhraseDetail(_ phrase: PracticePhrase) {
        activeSheet = .phraseDetail(phrase)
        showSheet = true
    }

    func dismissSheet() {
        showSheet = false
        activeSheet = nil
    }

    func dismiss() {
        cancelAutoStart()
        // TODO: Handle dismiss navigation
        AppLogger.ui.info("Scenario detail dismissed")
    }
}
