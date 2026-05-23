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

    var onTimeUp: (() -> Void)?
    
    private var timer: Timer?
    private var hideTask: Task<Void, Never>?

    init(durationInSeconds: Int) {
        self.remainingSeconds = durationInSeconds
    }

    func start() {
        isPaused = false
        timer?.invalidate()
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let manager = self else { return }
            
            Task { @MainActor in
                guard !manager.isPaused, manager.remainingSeconds > 0 else { return }
                manager.remainingSeconds -= 1
                manager.updateDisplayLogic()
                
                if manager.remainingSeconds <= 0 {
                    manager.timer?.invalidate()
                    manager.onTimeUp?()
                }
            }
        }
    }

    func pause() {
        isPaused = true
        timer?.invalidate()
    }

    func resume() { start() }

    func forceShowForControls() {
        displayMode = .peeking
        hideTask?.cancel()
        hideTask = Task {
            try? await Task.sleep(for: .seconds(5.0))
            guard !Task.isCancelled, remainingSeconds > 30 else { return }
            displayMode = .hidden
        }
    }

    private func updateDisplayLogic() {
        if remainingSeconds <= 30 {
            displayMode = .persistent
        } else if remainingSeconds == 120 || remainingSeconds == 60 {
            forceShowForControls()
        }
    }
}
