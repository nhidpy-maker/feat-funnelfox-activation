// EnglishTutor/Onboarding/OnboardingEngine.swift
import FactoryKit
import SwiftUI
import UIKit
import Observation
import os

// TODO json default
//  {
//             "type": "paywall",
//             "id": "Paywall 4",
//             "enabled": true,
//             "spec": {
//               "offering_id": "default"
//             }
//           },

@Observable
final class OnboardingEngine {
    let flow: FlowSpec
    let profile: OnboardingUserProfile
    let analytics: OnboardingAnalytics
    let tracker: HardDropTracker
    let resumeStore: OnboardingResumeStore
    let draftStore: OnboardingDraftStore
    let onCompleted: () -> Void

    /// Direction of the most recent screen change. Read by
    /// `OnboardingEngineView` to flip the slide-in transition: forward
    /// moves the new screen in from the trailing edge; backward from
    /// the leading edge. Defaults to `.forward` so the very first
    /// render uses the standard direction.
    enum Direction { case forward, backward }
    private(set) var lastDirection: Direction = .forward

    private(set) var currentIndex: Int = 0
    private let startedAt: Date = Date()
    private(set) var screensSeen: Int = 0
    private var currentScreenEnteredAt: Date = Date()

    private var willResignObserver: NSObjectProtocol?
    private var didBecomeActiveObserver: NSObjectProtocol?

    init(flow: FlowSpec,
         profile: OnboardingUserProfile,
         analytics: OnboardingAnalytics,
         tracker: HardDropTracker = HardDropTracker(),
         resumeStore: OnboardingResumeStore = OnboardingResumeStore(),
         draftStore: OnboardingDraftStore = OnboardingDraftStore(),
         onCompleted: @escaping () -> Void) {
        self.flow = flow
        self.profile = profile
        self.analytics = analytics
        self.tracker = tracker
        self.resumeStore = resumeStore
        self.draftStore = draftStore
        self.onCompleted = onCompleted
        self.currentIndex = Self.firstEnabledIndex(in: flow.screens, from: 0, isPremium: RevenueCatManager.shared.isPremium) ?? flow.screens.count
        // Resume from a saved screen if the screenId still exists in this flow
        // and the flow id matches. Mismatch → wipe and start fresh.
        if let saved = resumeStore.load() {
            if saved.flowId == flow.flowId,
               let idx = flow.screens.firstIndex(where: { $0.id == saved.screenId && $0.enabled }) {
                self.currentIndex = idx
            } else {
                resumeStore.clear()
                draftStore.clearAll()
            }
        }
        // DEBUG-only: `-OBStartScreen <id>` launch argument jumps the engine
        // to a specific screen id on boot. Lets the screenshot harness walk
        // through every renderer without having to script accessibility taps.
        #if DEBUG
        if let arg = Self.debugStartScreenArg(),
           let i = flow.screens.firstIndex(where: { $0.id == arg && $0.enabled }) {
            self.currentIndex = i
        }
        #endif

        if let pending = tracker.takePending() {
            let dwellMs = Int(Date().timeIntervalSince(pending.startedAt) * 1000)
            analytics.screenExit(flowId: pending.flowId,
                                 screenId: pending.screenId,
                                 screenIndex: pending.screenIndex,
                                 dwellMs: dwellMs,
                                 nextAction: .kill)
        }

        willResignObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil, queue: nil
        ) { [weak self] _ in
            self?.handleBackground()
        }
        didBecomeActiveObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil, queue: nil
        ) { [weak self] _ in
            self?.handleForeground()
        }
    }

    deinit {
        if let o = willResignObserver       { NotificationCenter.default.removeObserver(o) }
        if let o = didBecomeActiveObserver  { NotificationCenter.default.removeObserver(o) }
    }

    var currentScreen: ScreenEntry? {
        guard currentIndex < flow.screens.count else { return nil }
        return flow.screens[currentIndex]
    }

    var currentScreenId: String { currentScreen?.id ?? "" }

    /// 1-based position of the current question among all enabled question
    /// screens in the flow, and the total enabled-question count. Drives the
    /// continuous progress bar in `QuestionRenderer`. Disabled screens (those
    /// bucketed out for this user) are excluded so the bar always reaches
    /// 100% by the final question.
    func questionProgress(forCurrentIndex idx: Int? = nil) -> (position: Int, total: Int) {
        let target = idx ?? currentIndex
        var position = 0
        var total = 0
        for (i, screen) in flow.screens.enumerated() where screen.enabled {
            guard case .question = screen.spec else { continue }
            total += 1
            if i <= target { position += 1 }
        }
        return (position: max(position, 1), total: max(total, 1))
    }

    /// Whether a back button should be shown on the current screen.
    /// We never show back on Splash or the first OB story screen — anything
    /// after that, if there's a previous enabled screen, gets a chevron.
    var canGoBack: Bool {
        Self.previousEnabledIndex(in: flow.screens, before: currentIndex) != nil
    }

    /// Index of this story screen within the story chain (1-based), and
    /// total count of consecutive enabled stories starting from where OB01
    /// begins. Used to drive the segmented progress bar on OB01..OB06.
    func storyProgress(forCurrentIndex: Int? = nil) -> (position: Int, total: Int)? {
        let target = forCurrentIndex ?? currentIndex
        guard target < flow.screens.count,
              case .story = flow.screens[target].spec else { return nil }
        // Find run of consecutive enabled stories that contains `target`.
        var start = target
        while start > 0,
              flow.screens[start - 1].enabled,
              case .story = flow.screens[start - 1].spec {
            start -= 1
        }
        var end = target
        while end + 1 < flow.screens.count,
              flow.screens[end + 1].enabled,
              case .story = flow.screens[end + 1].spec {
            end += 1
        }
        return (position: target - start + 1, total: end - start + 1)
    }

    func advance() {
        emitExit(nextAction: .advance)
        tracker.clear()
        guard let next = Self.firstEnabledIndex(in: flow.screens, from: currentIndex + 1, isPremium: RevenueCatManager.shared.isPremium) else {
            complete()
            return
        }
        lastDirection = .forward
        currentIndex = next
    }

    func back() {
        emitExit(nextAction: .back)
        tracker.clear()
        guard let prev = Self.previousEnabledIndex(in: flow.screens, before: currentIndex, isPremium: RevenueCatManager.shared.isPremium) else {
            return
        }
        lastDirection = .backward
        currentIndex = prev
    }

    func recordScreenView() {
        guard let s = currentScreen else { return }
        screensSeen += 1
        currentScreenEnteredAt = Date()
        analytics.screenView(flowId: flow.flowId,
                             screenId: s.id,
                             screenType: Self.tag(for: s.spec),
                             screenIndex: currentIndex)
        tracker.markEntered(PendingScreen(
            flowId: flow.flowId,
            screenId: s.id,
            screenIndex: currentIndex,
            startedAt: currentScreenEnteredAt
        ))
        resumeStore.save(OnboardingResumeState(
            flowId: flow.flowId,
            screenId: s.id,
            screenIndex: currentIndex
        ))
    }

    private func emitExit(nextAction: OnboardingAnalytics.NextAction) {
        guard let s = currentScreen else { return }
        let dwellMs = Int(Date().timeIntervalSince(currentScreenEnteredAt) * 1000)
        analytics.screenExit(flowId: flow.flowId,
                             screenId: s.id,
                             screenIndex: currentIndex,
                             dwellMs: dwellMs,
                             nextAction: nextAction)
    }

    private func handleBackground() {
        emitExit(nextAction: .background)
    }

    private func handleForeground() {
        guard let s = currentScreen else { return }
        currentScreenEnteredAt = Date()
        analytics.screenView(flowId: flow.flowId,
                             screenId: s.id,
                             screenType: Self.tag(for: s.spec),
                             screenIndex: currentIndex)
        tracker.markEntered(PendingScreen(
            flowId: flow.flowId,
            screenId: s.id,
            screenIndex: currentIndex,
            startedAt: currentScreenEnteredAt
        ))
    }

    private func complete() {
        let dur = Int(Date().timeIntervalSince(startedAt))
        analytics.completed(flowId: flow.flowId, durationSeconds: dur, screensSeen: screensSeen)
        resumeStore.clear()
        draftStore.clearAll()
        print("[Onboarding] Block A complete — flowId=\(flow.flowId), duration=\(dur)s, screens=\(screensSeen)")
        onCompleted()
    }

    private static func firstEnabledIndex(in screens: [ScreenEntry], from start: Int, isPremium: Bool = false) -> Int? {
        var i = start
        while i < screens.count {
            if isBlockAEligible(screens[i], isPremium: isPremium) { return i }
            i += 1
        }
        return nil
    }

    private static func previousEnabledIndex(in screens: [ScreenEntry], before end: Int, isPremium: Bool = false) -> Int? {
        var i = end - 1
        while i >= 0 {
            let entry = screens[i]
            if case .paywall = entry.spec { return nil }
            if isBlockAEligible(entry, isPremium: isPremium) { return i }
            i -= 1
        }
        return nil
    }

    /// Block A only renders story / paywall / question. Paywall is skipped when user is already premium.
    /// Any finalize-type entry is silently skipped instead of crashing the flow.
    private static func isBlockAEligible(_ entry: ScreenEntry, isPremium: Bool = false) -> Bool {
        guard entry.enabled else { return false }
        switch entry.spec {
        case .story, .question: return true
        case .paywall: return !isPremium
        case .summary, .loading, .learningPath: return false
        }
    }

    #if DEBUG
    /// Read the optional `-OBStartScreen <id>` launch argument used by
    /// the verification harness. Returns nil if the flag is absent.
    private static func debugStartScreenArg() -> String? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-OBStartScreen"),
              i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    #endif

    private static func tag(for spec: ScreenSpec) -> String {
        switch spec {
        case .story:        return "story"
        case .paywall:      return "paywall"
        case .question:     return "question"
        case .summary:      return "summary"
        case .loading:      return "loading"
        case .learningPath: return "learning_path"
        }
    }
}

struct OnboardingEngineView: View {
    @Bindable var engine: OnboardingEngine
    @Injected(\.paywallGate) private var paywallGate

    var body: some View {
        // Cross-screen transitions: forward = new screen slides in
        // from the trailing edge + fades while the old slides out
        // toward the leading edge; backward reverses the edges. The
        // `.animation(...)` keyed on `engine.currentScreenId` drives
        // the transition via OnboardingMotion.entrySpring so screen
        // changes share the same spring vocabulary as in-screen entry
        // motion. ZStack base layer keeps the OnboardingBackground
        // stable across transitions so we don't double-paint the
        // gradient mid-swap.
        ZStack {
            if let s = engine.currentScreen {
                renderer(for: s)
                    .id(s.id)
                    .task(id: s.id) {
                        engine.recordScreenView()
                    }
                    .transition(
                        engine.lastDirection == .forward
                            ? OnboardingMotion.screenTransitionForward
                            : OnboardingMotion.screenTransitionBackward
                    )
            } else {
                Color.clear
            }
        }
        .animation(OnboardingMotion.entrySpring, value: engine.currentScreenId)
    }

    @ViewBuilder
    private func renderer(for entry: ScreenEntry) -> some View {
        let canBack = engine.canGoBack
        let backHandler: (() -> Void)? = canBack ? { engine.back() } : nil
        switch entry.spec {
        case .story(let s):
            let progress = engine.storyProgress()
            StoryRenderer(spec: s,
                          progressPosition: progress?.position,
                          progressTotal: progress?.total,
                          onAdvance: { engine.advance() },
                          onBack: s.showBackButton ? backHandler : nil)
        case .paywall(_):
            Color.clear.onAppear {
                switch entry.id {
                case PaywallPlacement.onboardingPaywall201.id:
                    paywallGate.show(.onboardingPaywall201) { _, _ in engine.advance() }
                case PaywallPlacement.onboardingPaywall202.id:
                    paywallGate.show(.onboardingPaywall202) { _, _ in engine.advance() }
                default:
                    engine.advance()
                }
            }
        case .question(let q):
            let progress = engine.questionProgress()
            QuestionRenderer(spec: q,
                             questionPosition: progress.position,
                             questionTotal: progress.total,
                             flowId: engine.flow.flowId,
                             profile: engine.profile,
                             analytics: engine.analytics,
                             onAdvance: { engine.advance() },
                             onBack: backHandler)
        case .summary, .loading, .learningPath:
            // Defensive net only — the index helpers should already have
            // skipped past these. If we somehow land here (e.g. a future
            // case added to ScreenSpec without updating isBlockAEligible),
            // render nothing instead of crashing.
            Color.clear.onAppear {
                AppLogger.app.warning("Block A engine reached finalize screen \(entry.id, privacy: .public) — Remote Config has stale entries; please clean up onboarding_active")
                engine.advance()
            }
        }
    }
}
