//
//  SpeakingViewModel.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import Foundation

enum HintSource: Sendable {
    case manual
    case auto
}

enum HintDismissReason: Sendable {
    case autoTimeout
    case micPressed
    case userTap
    case mascotStartedTTS
}

@MainActor
@Observable
final class SpeakingViewModel: BaseViewModel {

    private(set) var level: CEFRLevel
    private(set) var isTimerVisible: Bool = false
    private(set) var isTimerRunning: Bool = false
    private(set) var isMascotSpeaking: Bool = false
    private(set) var isSessionEnded: Bool = false
    private(set) var areControlsVisible: Bool = false
    var talkDurationSec: Int { level.talkDurationInSec }

    private(set) var hintContent: String? = nil
    private(set) var scaffoldCounter: Int = 0
    private(set) var isHintCooldownActive: Bool = false
    private var currentHintSource: HintSource?
    private var hintAutoFadeTask: Task<Void, Never>?
    private var hintCooldownTask: Task<Void, Never>?
    private var idleWatcherTask: Task<Void, Never>?
    private var controlsAutoHideTask: Task<Void, Never>?
    var isHintBubbleVisible: Bool {
         !isSessionEnded && isTimerVisible && areControlsVisible
     }

    init(level: CEFRLevel = .a1) {
        self.level = level
    }

    func startSession() {
        isTimerVisible = true
        isTimerRunning = false
        isSessionEnded = false
        scaffoldCounter = 0
        areControlsVisible = true
        scheduleControlsAutoHide()
    }

    func userDidTapScreen() {
        guard !isSessionEnded else { return }
        areControlsVisible = true
        // Pause auto-hide khi hint bubble đang hiện; hint dismiss sẽ resume
        if hintContent == nil {
            scheduleControlsAutoHide()
        } else {
            cancelControlsAutoHide()
        }
    }

    private func scheduleControlsAutoHide() {
        cancelControlsAutoHide()
        controlsAutoHideTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, !isSessionEnded else { return }
            areControlsVisible = false
        }
    }

    private func cancelControlsAutoHide() {
        controlsAutoHideTask?.cancel()
        controlsAutoHideTask = nil
    }

    func mascotDidStartSpeaking() {
        isMascotSpeaking = true
        isTimerRunning = false
        if hintContent != nil {
            dismissHint(reason: .mascotStartedTTS)
        }
        cancelIdleWatcher()
    }

    func mascotDidFinishSpeaking() {
        isMascotSpeaking = false
        guard !isSessionEnded, isTimerVisible else { return }
        isTimerRunning = true
        startIdleWatcher()
    }

    func userDidPressMic() {
        cancelIdleWatcher()
        if hintContent != nil {
            dismissHint(reason: .micPressed)
        }
        cancelHintCooldown()
    }

    func didTapHintBubble() {
        if hintContent == nil {
            requestHint(source: .manual)
        } else {
            dismissHint(reason: .userTap)
        }
    }

    func handleTimesUp() {
        endSession()
    }

    func tapFinishEarly() {
        endSession()
    }

    func confirmExit() {
        endSession()
    }
    
    func requestHint(source: HintSource) {
        guard !isSessionEnded else { return }

        switch source {
        case .manual:
            guard !isMascotSpeaking else { return }
            showHint(source: .manual)

        case .auto:
            // US-03 AC2(b)
            guard !isMascotSpeaking,
                hintContent == nil,
                !isHintCooldownActive
            else { return }
            showHint(source: .auto)
        }
    }

    private func showHint(source: HintSource) {
        hintContent = "Try: Nice to meet you too, Jamie."

        currentHintSource = source
        scaffoldCounter += 1

        // Khi hint bubble hiện, force show controls & pause auto-hide
        areControlsVisible = true
        cancelControlsAutoHide()

        cancelIdleWatcher()

        hintAutoFadeTask?.cancel()
        hintAutoFadeTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, hintContent != nil else { return }
            dismissHint(reason: .autoTimeout)
        }
    }

    func dismissHint(reason: HintDismissReason) {
        guard hintContent != nil else { return }
        let wasAuto = (currentHintSource == .auto)

        hintContent = nil
        currentHintSource = nil
        hintAutoFadeTask?.cancel()

        // BR11:
        if wasAuto, reason != .micPressed {
            startHintCooldown()
        }

        if !isMascotSpeaking, !isSessionEnded, isTimerVisible {
            startIdleWatcher()
        }

        // Resume auto-hide controls sau khi hint dismiss
        if !isSessionEnded, areControlsVisible {
            scheduleControlsAutoHide()
        }
    }

    private func startIdleWatcher() {
        cancelIdleWatcher()
        idleWatcherTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            requestHint(source: .auto)
        }
    }

    private func cancelIdleWatcher() {
        idleWatcherTask?.cancel()
        idleWatcherTask = nil
    }

    private func startHintCooldown() {
        cancelHintCooldown()
        isHintCooldownActive = true
        hintCooldownTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(15))
            guard !Task.isCancelled else { return }
            isHintCooldownActive = false
        }
    }

    private func cancelHintCooldown() {
        hintCooldownTask?.cancel()
        hintCooldownTask = nil
        isHintCooldownActive = false
    }

    private func endSession() {
        isTimerRunning = false
        isSessionEnded = true
        cancelIdleWatcher()
        cancelHintCooldown()
        cancelControlsAutoHide()
        hintAutoFadeTask?.cancel()
        hintContent = nil
        currentHintSource = nil
    }
}
