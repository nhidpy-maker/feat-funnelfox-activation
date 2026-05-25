//
//  ControlManager.swift
//  IIP505
//
//  Created by Đoàn Quang on 23/5/26.
//

import Foundation

// Manager quản lý việc (auto)ẩn/hiện các component khi chạm vào màn hìhn (AC3)
@MainActor
@Observable
final class ControlManager {
    private(set) var areControlsVisible: Bool = false
    private var autoHideTask: Task<Void, Never>?
    
    // AC3.1: Tap màn hình -> Hiển thị controls
    // AC3.2: Auto-hide sau 5s
    // AC3.3: Tap thêm trong 5s -> Reset 5s timer
    func showControls(for duration: Double) {
        areControlsVisible = true
        autoHideTask?.cancel()
        autoHideTask = Task {
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            areControlsVisible = false
        }
    }
    
    func hideControls() {
        autoHideTask?.cancel()
        areControlsVisible = false
    }
}
