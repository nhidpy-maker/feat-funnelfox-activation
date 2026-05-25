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

    // AC10.1: Default — timer ẩn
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
                
                // AC11.1: Countdown reach 0 -> Trigger end Talk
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

    // AC10.5: User tap màn hình -> Timer hiển thị giá trị hiện tại trong 5s controls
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
            // AC10.4: Còn 30s — persistent -> Hiển thị timer persistent
            displayMode = .persistent
        } else if remainingSeconds == 120 || remainingSeconds == 60 {
            // AC10.2 & AC10.3: Còn 2 phút / 1 phút — peek 5s
            forceShowForControls()
        }
    }
}
