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

struct PracticeWord: Identifiable {
    let id = UUID()
    let word: String
    let level: WordLevel
}

enum WordLevel: String {
    case beginner = "bắt đầu"
    case intermediate = "trung bình"
    case advanced = "nâng cao"
}

struct PracticePhrase: Identifiable {
    let id = UUID()
    let english: String
    let highlightedParts: [String]
    let vietnamese: String
}

// MARK: - ViewModel

@MainActor
@Observable
final class ScenarioDetailViewModel: BaseViewModel {

    private(set) var scenario: ScenarioDetail
    private(set) var autoStartCountdown: Int = 5
    private(set) var isAutoStartEnabled: Bool = true

    private var countdownTimer: Timer?

    init() {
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
                PracticeWord(word: "catch up", level: .beginner),
                PracticeWord(word: "catch up", level: .beginner),
                PracticeWord(word: "catch up", level: .beginner),
                PracticeWord(word: "catch up", level: .beginner),
                PracticeWord(word: "catch up", level: .beginner),
                PracticeWord(word: "catch up", level: .beginner)
            ],
            phrases: [
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[name]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!"
                ),
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[tên]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!"
                ),
                PracticePhrase(
                    english: "Hi, I'm [name] — nice to meet you!",
                    highlightedParts: ["[tên]"],
                    vietnamese: "Chào bạn, mình là [tên] — rất vui được gặp bạn!"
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

    func dismiss() {
        cancelAutoStart()
        // TODO: Handle dismiss navigation
        AppLogger.ui.info("Scenario detail dismissed")
    }
}
