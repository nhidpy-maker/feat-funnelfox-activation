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
    let id: String = UUID().uuidString
    let english: String
    let vietnamese: String
}

struct WordExample: Identifiable {
    let id: String = UUID().uuidString
    let english: String
    let highlightedWord: String
    let vietnamese: String
    let highlightedVietnamese: String
}

struct PracticeWord: Identifiable {
    let id: String = UUID().uuidString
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
    let id: String = UUID().uuidString
    let english: String
    let highlightedWord: String
    let vietnamese: String
    let highlightedVietnamese: String
}

struct PracticePhrase: Identifiable {
    let id: String = UUID().uuidString
    let english: String
    let highlightedParts: [String]
    let vietnamese: String
    let examples: [PhraseExample]
}

enum ScenarioDetailSheet: Identifiable {
    case wordDetail(PracticeWord)
    case phraseDetail(PracticePhrase)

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

// MARK: - ViewModel

@MainActor
@Observable
final class ScenarioDetailViewModel: BaseViewModel {

    private(set) var id: String
    private(set) var scenario: ScenarioDetail
    private(set) var step: ScenarioStep = .situation
    private(set) var isStartingLesson: Bool = false

    private(set) var activeSheet: ScenarioDetailSheet?

    init(id: String) {
        self.id = id
        self.scenario = Self.makeMockScenario()
    }

    private static func makeMockScenario() -> ScenarioDetail {
        ScenarioDetail(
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
                        WordExample(english: "She's very possessive about her toys and finds it hard to share", highlightedWord: "share", vietnamese: "Cô ấy rất keo kiệt về đồ chơi của mình và khó chia sẻ", highlightedVietnamese: "chia sẻ"),
                        WordExample(english: "She's very possessive about her toys and finds it hard to share", highlightedWord: "share", vietnamese: "Cô ấy rất keo kiệt về đồ chơi của mình và khó chia sẻ", highlightedVietnamese: "chia sẻ")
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
                        WordExample(english: "Let's catch up over coffee sometime", highlightedWord: "catch up", vietnamese: "Hãy gặp nhau", highlightedVietnamese: "gặp nhau"),
                        WordExample(english: "I need to catch up on my reading", highlightedWord: "catch up", vietnamese: "Tôi cần bắt kịp", highlightedVietnamese: "bắt kịp")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy gặp nhau", highlightedVietnamese: "gặp nhau")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy gặp nhau", highlightedVietnamese: "gặp nhau")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy gặp nhau", highlightedVietnamese: "gặp nhau")
                    ]
                ),
                PracticeWord(
                    word: "catch up", level: .beginner,
                    pronunciation: "/kætʃ ʌp/", partOfSpeech: "phrasal verb",
                    definition: "to reach the same level or standard as someone or something",
                    synonyms: [WordSynonym(english: "keep up", vietnamese: "theo kịp")],
                    examples: [
                        WordExample(english: "Let's catch up over coffee", highlightedWord: "catch up", vietnamese: "Hãy gặp nhau", highlightedVietnamese: "gặp nhau")
                    ]
                )
            ],
            phrases: [
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    examples: [
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là Minh", highlightedVietnamese: "Minh"),
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là Minh", highlightedVietnamese: "Minh")
                    ]
                ),
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    examples: [
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là Minh", highlightedVietnamese: "Minh"),
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là Minh", highlightedVietnamese: "Minh")
                    ]
                ),
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!",
                    examples: [
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là Minh", highlightedVietnamese: "Minh"),
                        PhraseExample(english: "Hi, I'm Minh — nice to meet you!", highlightedWord: "Minh", vietnamese: "Chào bạn, mình là Minh", highlightedVietnamese: "Minh")
                    ]
                )
            ]
        )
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
            beginStartingLesson()
        }
    }

    func beginStartingLesson() {
        isStartingLesson = true
    }

    func showWordDetail(_ word: PracticeWord) {
        activeSheet = .wordDetail(word)
    }

    func showPhraseDetail(_ phrase: PracticePhrase) {
        activeSheet = .phraseDetail(phrase)
    }

    func dismissSheet() {
        activeSheet = nil
    }
}
