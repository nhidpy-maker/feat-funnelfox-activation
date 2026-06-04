import Foundation
import Observation
import os

@MainActor
@Observable
final class OnboardingFinalizeViewModel {
    enum State: Equatable {
        case summary
        case submitting
        case submitted(LearningPath)   // API success — phase 4 flipped green, holding briefly
        case failed(message: String)
        case completed(LearningPath)
    }

    private(set) var state: State = .summary
    /// Bumps every time the user retries from `.failed`. The view tags the
    /// LoadingRenderer with `.id(attemptId)` so retry forces a fresh mount
    /// and the phase animation restarts from the first milestone.
    private(set) var attemptId: Int = 0

    /// Resumed by `onLoadingAnimationFinished()` when the LoadingRenderer's
    /// milestone path has fully played through (green check + brief hold).
    /// `submit()` awaits this before flipping to `.completed`, so navigation
    /// never outruns the animation even when the backend wins the race.
    private var animationFinishedContinuation: CheckedContinuation<Void, Never>?

    let content: FinalizeFlowConfig
    let profile: OnboardingUserProfile
    private let submitUseCase: SubmitOnboardingUseCase
    private let analytics: OnboardingAnalytics
    private let tracker: HardDropTracker
    private let networkMonitor: NetworkMonitor
    private let onDone: (LearningPath) -> Void

    private let blockId = "finalize"
    private let startedAt = Date()
    private var screensSeen = 0
    private var currentScreenEnteredAt = Date()

    init(content: FinalizeFlowConfig,
         profile: OnboardingUserProfile,
         submitUseCase: SubmitOnboardingUseCase,
         analytics: OnboardingAnalytics,
         tracker: HardDropTracker,
         networkMonitor: NetworkMonitor,
         onDone: @escaping (LearningPath) -> Void) {
        self.content = content
        self.profile = profile
        self.submitUseCase = submitUseCase
        self.analytics = analytics
        self.tracker = tracker
        self.networkMonitor = networkMonitor
        self.onDone = onDone
    }

    // MARK: - Actions

    func tapContinueOnSummary() {
        guard case .summary = state else { return }
        guard networkMonitor.isConnected else { return }
        Task { await submit() }
    }

    func tapRetry() {
        guard case .failed = state else { return }
        guard networkMonitor.isConnected else { return }
        attemptId += 1
        Task { await submit() }
    }

    /// Called by the LoadingRenderer once the milestone path has fully
    /// played (snake reached phase 4, green check shown, brief hold elapsed).
    /// Resumes `submit()`'s wait so it can advance to `.completed`.
    func onLoadingAnimationFinished() {
        animationFinishedContinuation?.resume()
        animationFinishedContinuation = nil
    }

    func tapContinueOnLearningPath() {
        guard case .completed(let path) = state else { return }
        emitExit(screenId: content.learningPathScreenId, nextAction: .advance)
        analytics.completed(flowId: blockId,
                            durationSeconds: Int(Date().timeIntervalSince(startedAt)),
                            screensSeen: screensSeen)
        tracker.clear()
        onDone(path)
    }

    // MARK: - Lifecycle (called by the view on appear)

    func didAppear(state newState: State) {
        let screenId = self.screenId(for: newState)
        screensSeen += 1
        currentScreenEnteredAt = Date()
        analytics.screenView(flowId: blockId,
                             screenId: screenId,
                             screenType: screenType(for: newState),
                             screenIndex: screenIndex(for: newState))
        tracker.markEntered(PendingScreen(
            flowId: blockId,
            screenId: screenId,
            screenIndex: screenIndex(for: newState),
            startedAt: currentScreenEnteredAt
        ))
    }

    // MARK: - Submission

    private enum SubmitError: Error { case lostInternet, timedOut }
    private enum SubmitOutcome {
        case response(LearningPath)
        case disconnected
        case timedOut
    }

    /// Hard upper bound on a single submission attempt — independent of
    /// URLSession's own timeout. LLM-backed onboarding responses can run
    /// well past a minute on dev; 120s is the last-ditch fallback used
    /// only if `loading_spec` is missing entirely. Otherwise the timeout
    /// is taken from `loading_spec.min_duration_ms` (RC-controlled).
    private static let defaultSubmissionTimeoutSeconds: TimeInterval = 120

    /// Minimum time the LoadingRenderer stays on screen once we enter
    /// `.submitting`, regardless of how fast the API returns. Decoupled
    /// from `loading_spec.min_duration_ms` (which is the API timeout) so
    /// shortening the perceived wait doesn't also shorten the timeout.
    private static let minVisibleLoadingMs: Int = 8000

    private var submissionTimeoutSeconds: TimeInterval {
        content.loadingSpec.map { TimeInterval($0.minDurationMs) / 1000 }
            ?? Self.defaultSubmissionTimeoutSeconds
    }

    private func submit() async {
        emitExit(screenId: content.summaryScreenId, nextAction: .advance)
        state = .submitting
        let submissionStart = Date()
        let submission = profile.makeSubmission()
        do {
            let path = try await raceSubmission(submission)
            // Floor — keep loading visible at least `minVisibleLoadingMs`
            // from the moment we entered `.submitting`. This is "min visible
            // time", NOT an additive hold, so a slow POST doesn't pay the
            // floor twice.
            let elapsedMs = Int(Date().timeIntervalSince(submissionStart) * 1000)
            let remainingMs = max(0, Self.minVisibleLoadingMs - elapsedMs)
            if remainingMs > 0 {
                try? await Task.sleep(for: .milliseconds(remainingMs))
            }
            // Phase 4 flips to green via the LoadingRenderer. We wait for it
            // to finish its milestone-path animation (snake to phase 4 +
            // green-check + brief hold) before swapping to the learning-path
            // screen, so the animation is never cut off by a fast backend.
            state = .submitted(path)
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                // Stale continuation guard — a prior submit() that was
                // cancelled mid-await could leave one dangling; resume it
                // to avoid leaking.
                animationFinishedContinuation?.resume()
                animationFinishedContinuation = cont
            }
            state = .completed(path)
        } catch SubmitError.lostInternet {
            AppLogger.network.error("Onboarding: lost internet during submission")
            state = .failed(message: "Lost internet connection. Reconnect and try again.")
        } catch SubmitError.timedOut {
            AppLogger.network.error("Onboarding: submission timed out after \(self.submissionTimeoutSeconds)s")
            state = .failed(message: "Request timed out. Please try again.")
        } catch {
            AppLogger.network.error("Onboarding: submission failed: \(error.localizedDescription)")
            state = .failed(message: error.localizedDescription)
        }
    }

    /// Races three outcomes:
    ///   1. The submission completes with a learning path.
    ///   2. NetworkMonitor reports disconnect → bail without waiting for
    ///      URLSession's own ~60s timeout.
    ///   3. 30-second hard ceiling → bail even if the connection is still
    ///      technically alive (server hung).
    /// First winner cancels the others.
    private func raceSubmission(_ submission: OnboardingSubmission) async throws -> LearningPath {
        let submitUseCase = self.submitUseCase
        let networkMonitor = self.networkMonitor
        let timeoutSeconds = submissionTimeoutSeconds

        return try await withThrowingTaskGroup(of: SubmitOutcome.self) { group in
            group.addTask {
                .response(try await submitUseCase.execute(submission))
            }
            // Observation doesn't expose change streams natively; polling
            // at 500ms is the simplest cancellable approach and covers
            // the worst-case wait (30s ÷ 0.5s = 60 ticks).
            group.addTask {
                while !Task.isCancelled {
                    try await Task.sleep(for: .milliseconds(500))
                    let connected = await MainActor.run { networkMonitor.isConnected }
                    if !connected { return .disconnected }
                }
                throw CancellationError()
            }
            group.addTask {
                try await Task.sleep(for: .seconds(timeoutSeconds))
                return .timedOut
            }

            guard let first = try await group.next() else {
                group.cancelAll()
                throw SubmitError.timedOut
            }
            group.cancelAll()

            switch first {
            case .response(let path): return path
            case .disconnected:       throw SubmitError.lostInternet
            case .timedOut:           throw SubmitError.timedOut
            }
        }
    }

    // MARK: - Helpers

    private func emitExit(screenId: String, nextAction: OnboardingAnalytics.NextAction) {
        let dwellMs = Int(Date().timeIntervalSince(currentScreenEnteredAt) * 1000)
        analytics.screenExit(flowId: blockId,
                             screenId: screenId,
                             screenIndex: screenIndex(for: state),
                             dwellMs: dwellMs,
                             nextAction: nextAction)
    }

    private func screenId(for state: State) -> String {
        switch state {
        case .summary:                                return content.summaryScreenId
        case .submitting, .submitted, .failed:        return content.loadingScreenId
        case .completed:                              return content.learningPathScreenId
        }
    }

    private func screenType(for state: State) -> String {
        switch state {
        case .summary:                                return "summary"
        case .submitting, .submitted, .failed:        return "loading"
        case .completed:                              return "learning_path"
        }
    }

    private func screenIndex(for state: State) -> Int {
        switch state {
        case .summary:                                return 0
        case .submitting, .submitted, .failed:        return 1
        case .completed:                              return 2
        }
    }
}
