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
    
    var isAutoHintEnabled: Bool = true // TODO: sau set theo remote config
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
        // AC5.1: Start idle counter -> Đếm 5 giây. Reset khi user press MIC hoặc mascot start TTS
        guard idleLoopCount < 3, !isMicPressed(), !isTTSPlaying(), !isHintBubbleVisible, !isHintCooldownActive else { return }
        
        idleTask = Task {
            try? await Task.sleep(for: .seconds(5.0))
            guard !Task.isCancelled else { return }
            triggerHint(isManual: true)
        }
    }
    
    func dismissHint(isAutoFade: Bool = false, isMicPressed: Bool = false) {
        // AC5.6: User press MIC trong loop -> Reset idle counter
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
            // AC5.5: Idle expire lần 4 (n=4) -> STOP loop
            guard idleLoopCount < 3, !isMicPressed(), !isTTSPlaying(), !isHintBubbleVisible, !isHintCooldownActive else { return }
            // AC5.2, AC5.3, AC5.4: Idle expire lần 1, 2, 3 -> Mascot follow-up utterance + show hint
            idleLoopCount += 1
        }
        cancelIdle()
        
        // AC6.1 & AC6.2: auto_show_hint logic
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
