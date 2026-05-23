//
//  HintManager.swift
//  IIP505
//
//  Created by Đoàn Quang on 23/5/26.
//

import Foundation

// Manager quản lý việc ẩn/hiện hint (AC5, AC6)
@MainActor
@Observable
final class HintManager {
    private(set) var hintContent: String? = nil
    private(set) var isHintCooldownActive: Bool = false
    private(set) var idleLoopCount: Int = 0
    
    var isAutoHintEnabled: Bool = true // sau set theo remote config
    var isHintBubbleVisible: Bool { hintContent != nil }
    
    private var cachedHint: String? = nil
    private var idleTask: Task<Void, Never>?
    private var fadeTask: Task<Void, Never>?
    private var cooldownTask: Task<Void, Never>?
    
    var isMicPressed: () -> Bool = { false }
    var isTTSPlaying: () -> Bool = { false }
    
    func updateCachedHint(_ hint: String) {
        self.cachedHint = hint
    }
    
    func startIdleCounter() {
        cancelIdle()
        guard idleLoopCount < 3, !isMicPressed(), !isTTSPlaying(), !isHintBubbleVisible, !isHintCooldownActive else { return }
        
        idleTask = Task {
            try? await Task.sleep(for: .seconds(5.0))
            guard !Task.isCancelled else { return }
            triggerHint(isManual: true)
        }
    }
    
    func dismissHint(isAutoFade: Bool = false, isMicPressed: Bool = false) {
        hintContent = nil
        fadeTask?.cancel()
        
        if(isMicPressed) {
            cancelCooldown()
        } else if(isAutoFade) {
            startCooldown()
        }
        
        if(!isMicPressed && !isTTSPlaying()) {
            startIdleCounter()
        }
    }
    
    func resetLoopCount() { idleLoopCount = 0 }
    
    func triggerManualHint() { triggerHint(isManual: true) }
    
    func cancelIdle() { idleTask?.cancel() }
    
    func cancelCooldown() {
        cooldownTask?.cancel()
        isHintCooldownActive = false
    }
    
    private func triggerHint(isManual: Bool) {
        if(!isManual) {
            guard idleLoopCount < 3, !isMicPressed(), !isTTSPlaying(), !isHintBubbleVisible, !isHintCooldownActive else { return }
            idleLoopCount += 1
        }
        cancelIdle()
        
        if(isAutoHintEnabled || isManual) {
            hintContent = cachedHint ?? "Try saying your name"
            fadeTask?.cancel()
            fadeTask = Task {
                try? await Task.sleep(for: .seconds(10.0))
                guard !Task.isCancelled else { return }
                dismissHint(isAutoFade: true)
            }
        } else {
            hintContent = nil
        }
    }
    
    private func startCooldown() {
        cancelCooldown()
        isHintCooldownActive = true
        cooldownTask = Task {
            try? await Task.sleep(for: .seconds(15.0))
            guard !Task.isCancelled else { return }
            isHintCooldownActive = false
        }
    }
}
