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
