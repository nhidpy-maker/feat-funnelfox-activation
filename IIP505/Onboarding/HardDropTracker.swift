import Foundation

/// One pending screen captured at mount time. Persisted to UserDefaults so
/// that — if the user kills the app — the next launch can fire an
/// `onboarding_screen_exit` with `next_action: "kill"` (spec §6.2).
struct PendingScreen: Codable, Equatable {
    let flowId: String
    let screenId: String
    let screenIndex: Int
    let startedAt: Date
}

/// UserDefaults-backed persistence of the currently-mounted onboarding
/// screen. `markEntered` writes; `clear` wipes (after a clean advance/back);
/// `takePending` reads + clears in one shot (used on engine init to detect
/// a hard drop from a previous session).
final class HardDropTracker {
    private let defaults: UserDefaults
    private let key = "onboarding_current_screen"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func markEntered(_ screen: PendingScreen) {
        guard let data = try? JSONEncoder().encode(screen) else { return }
        defaults.set(data, forKey: key)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }

    /// Returns and clears any pending screen from a previous session.
    /// Second call returns nil.
    func takePending() -> PendingScreen? {
        guard let data = defaults.data(forKey: key),
              let pending = try? JSONDecoder().decode(PendingScreen.self, from: data) else {
            return nil
        }
        defaults.removeObject(forKey: key)
        return pending
    }
}
