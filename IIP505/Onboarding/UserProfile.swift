import Foundation
import Observation

@Observable
final class UserProfile {

    private enum Key {
        static let name = "profile.name"
        static let level = "profile.level"
        static let onboarded = "profile.onboarded"
        /// Stable per-device UUID. Generated lazily on first read so
        /// every API call (`/v1/scoring/overall`, learning-path, etc.)
        /// has a consistent identifier across launches.
        static let userId = "profile.userId"
        /// Extra fields needed by `/v1/learning-path/generate`. We
        /// don't surface all of these in the onboarding UI yet —
        /// `completeOnboarding` derives them from `level`.
        static let currentCefr     = "profile.currentCefr"
        static let targetCefr      = "profile.targetCefr"
        static let specificTarget  = "profile.specificTarget"
        static let ageYears        = "profile.ageYears"
        static let deadlineWeeks   = "profile.deadlineWeeks"
        static let l1Language      = "profile.l1Language"
    }

    private let defaults: UserDefaults

    var name: String {
        didSet { defaults.set(name, forKey: Key.name) }
    }
    var level: Level {
        didSet { defaults.set(level.rawValue, forKey: Key.level) }
    }
    var onboarded: Bool {
        didSet { defaults.set(onboarded, forKey: Key.onboarded) }
    }

    /// Stable UUID for backend lookups. Auto-generated on first read.
    /// Use this for `/v1/scoring/overall`, `/v1/learning-path/*`, and
    /// any other endpoint that needs `user_id`.
    let userId: String

    // ─────────── Learning-path inputs (for /v1/learning-path/generate)
    var currentCefr: String {
        didSet { defaults.set(currentCefr, forKey: Key.currentCefr) }
    }
    var targetCefr: String {
        didSet { defaults.set(targetCefr, forKey: Key.targetCefr) }
    }
    var specificTarget: String {
        didSet { defaults.set(specificTarget, forKey: Key.specificTarget) }
    }
    var ageYears: Int {
        didSet { defaults.set(ageYears, forKey: Key.ageYears) }
    }
    var deadlineWeeks: Int {
        didSet { defaults.set(deadlineWeeks, forKey: Key.deadlineWeeks) }
    }
    var l1Language: String {
        didSet { defaults.set(l1Language, forKey: Key.l1Language) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.name = defaults.string(forKey: Key.name) ?? ""
        if let raw = defaults.string(forKey: Key.level), let parsed = Level(rawValue: raw) {
            self.level = parsed
        } else {
            self.level = .beginner
        }
        self.onboarded = defaults.bool(forKey: Key.onboarded)
        if let existing = defaults.string(forKey: Key.userId) {
            self.userId = existing
        } else {
            let new = UUID().uuidString
            defaults.set(new, forKey: Key.userId)
            self.userId = new
        }
        self.currentCefr    = defaults.string(forKey: Key.currentCefr) ?? "A1"
        self.targetCefr     = defaults.string(forKey: Key.targetCefr)  ?? "B1"
        self.specificTarget = defaults.string(forKey: Key.specificTarget)
                              ?? "Speak confidently in everyday situations"
        self.ageYears       = defaults.object(forKey: Key.ageYears) as? Int ?? 25
        self.deadlineWeeks  = defaults.object(forKey: Key.deadlineWeeks) as? Int ?? 12
        self.l1Language     = defaults.string(forKey: Key.l1Language) ?? "vi"
    }

    /// Validate + persist onboarding answers. Returns false if the name is
    /// empty after trimming; in that case nothing is written. Caller is
    /// expected to keep the user on the onboarding screen.
    ///
    /// Derives `currentCefr`/`targetCefr` from `level` so the rest of
    /// the API call surface (`/v1/learning-path/generate`,
    /// `/v1/scoring/overall`) has values without us asking the user
    /// extra onboarding questions yet:
    ///   beginner     → A1 → B1
    ///   intermediate → A2 → B2
    ///   advanced     → B1 → C1
    @discardableResult
    func completeOnboarding(name: String, level: Level) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        self.name = trimmed
        self.level = level
        switch level {
        case .beginner:     currentCefr = "A1"; targetCefr = "B1"
        case .intermediate: currentCefr = "A2"; targetCefr = "B2"
        case .advanced:     currentCefr = "B1"; targetCefr = "C1"
        }
        self.onboarded = true
        return true
    }

    /// App-wide singleton. `RootView` observes this. Onboarding writes to it,
    /// ChatView reads from it.
    static let shared = UserProfile()
}
