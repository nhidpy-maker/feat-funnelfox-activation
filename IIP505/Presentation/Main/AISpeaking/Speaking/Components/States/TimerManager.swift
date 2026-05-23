//
//  TimerManager.swift
//  IIP505
//
//  Created by Đoàn Quang on 23/5/26.
//

import Foundation

// Manager quản lý state cho timer đếm ngược phần speaking (AC10)

enum TimerDisplayMode { case hidden, peeking, persistent }

@MainActor
@Observable
final class TimerManager {
    private(set) var remainingSeconds: Int
    private(set) var displayMode: TimerDisplayMode = .hidden
    private(set) var isPaused: Bool = false

    private let totalDuration: Int
    private var timerTask: Task<Void, Never>?

    var onTimeUp: (() -> Void)?

    init(durationInSeconds: Int) {
        self.totalDuration = durationInSeconds
        self.remainingSeconds = durationInSeconds
    }

    func start() {
        isPaused = true
        timerTask?.cancel()
        timerTask = Task {
            while remainingSeconds > 0 && !isPaused {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                remainingSeconds -= 1
                updateDisplayLogic()
                if remainingSeconds <= 0 {
                    onTimeUp?()
                    break
                }
            }
        }
    }

    func pause() {
        isPaused = true
        timerTask?.cancel()
    }

    func resume() { start() }

    func forceShowForControls() {
        guard displayMode == .hidden else { return }
        displayMode = .peeking
        Task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, remainingSeconds > 30 else { return }
            displayMode = .hidden
        }
    }

    private func updateDisplayLogic() {
        if remainingSeconds <= 30 {
            displayMode = .persistent
        } else if remainingSeconds == 120 || remainingSeconds == 60 {
            displayMode = .peeking
            Task {
                try? await Task.sleep(for: .seconds(5.0))
                guard !Task.isCancelled, remainingSeconds > 30 else { return }
                displayMode = .hidden
            }
        }
    }
}
