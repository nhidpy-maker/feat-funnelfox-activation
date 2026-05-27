//
//  RecordingManager.swift
//  IIP505
//
//  Created by Đoàn Quang on 23/5/26.
//

import Foundation
import os

// Manager quản lý state của tác vụ recording (AC2, AC7)
@MainActor
@Observable
final class RecordingManager {
    private(set) var  isSpeechAvailable: Bool = false
    private(set) var isRecording: Bool = false
    private(set) var liveTranscript: String = ""
    
    private var holdSuccessCount: Int {
        get { UserDefaults.standard.integer(forKey: "hold_success_count") }
        set { UserDefaults.standard.set(newValue, forKey: "hold_success_count") }
    }
    
    var showMicLabel: Bool { holdSuccessCount < 10 }
    private var recordStartTimeStamp: Date?
    private var recordingTask: Task<Void, Never>?
    private var maxDurationTask: Task<Void, Never>?
    private var stopRecordingTask: Task<Void, Never>?
    private var revealTask: Task<Void, Never>?
    
    var onBargeIn: (() -> Void)?
    var onRecordingTooShort: (() -> Void)?
    var onSpeechNotRecognized: (() -> Void)?
    var onRecordingFinished: ((String, URL?) -> Void)?
    
    private let recordingUseCase: any RecordingUseCase
    
    init(recordingUseCase: any RecordingUseCase) {
        self.recordingUseCase = recordingUseCase
    }
    
    // AC2.7: Mic permission chưa cấp -> Modal xin quyền
    func requestPermission() async {
        isSpeechAvailable = await recordingUseCase.requestPermission()
    }
    
    // AC2.1: Press & hold MIC -> Start record audio
    func holdMic(isTTSPLaying: Bool) {
        if isTTSPLaying { onBargeIn?() }
        isRecording = true
        liveTranscript = ""
        recordStartTimeStamp = Date()
        
        stopRecordingTask?.cancel()
        recordingTask?.cancel()
        recordingTask = Task {
            do {
                let stream = try await recordingUseCase.startListening()
                for await transcript in stream {
                    guard !Task.isCancelled else { break }
                    revealTranscipt(target: transcript.text)
                }
            } catch {
                isRecording = false
                AppLogger.app.error("Failed to record: \(error)")
            }
        }
        
        maxDurationTask?.cancel()
        maxDurationTask = Task {
            try? await Task.sleep(for: .seconds(30))
            guard !Task.isCancelled else { return }
            releaseMic()
        }
    }
    
    // AC2.2: Release MIC -> Stop record. Upload audio
    func releaseMic() {
        guard isRecording else { return }
        isRecording = false
        maxDurationTask?.cancel()
        
        let duration = Date().timeIntervalSince(recordStartTimeStamp ?? Date())
        // AC2.3: Audio < 1s khi release -> Hold quá ngắn -> KHÔNG xử lý turn
        if(duration < 1.0) {
            Task { _ = await recordingUseCase.stopListening() }
            recordingTask?.cancel()
            onRecordingTooShort?()
            return
        }
        
        // AC2.4: Hold >= 1s + có speech -> Tính 1 hold thành công. Increment hold_success_count
        holdSuccessCount += 1
        stopRecordingTask = Task {
            try? await Task.sleep(for: .seconds(1.0))
            guard !Task.isCancelled else { return }
            
            let audioUrl = await recordingUseCase.stopListening()
            _ = await recordingTask?.value
            recordingTask = nil
            
            let committedText = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
            // AC7.1 & AC7.2: ASR fail -> Show TOAST
            // TODO (AC7.4): Đếm 3 lần liên tiếp ASR fail -> Toast extra "Hãy kiểm tra mic"
            if(committedText.isEmpty) {
                onSpeechNotRecognized?()
            } else {
                onRecordingFinished?(committedText, audioUrl)
            }
        }
        revealTask?.cancel()
    }
    
    private func revealTranscipt(target: String) {
        if(!target.hasPrefix(liveTranscript)) {
            liveTranscript = target
            return
        }
        
        let remaining = String(target.dropFirst(liveTranscript.count))
        let words = remaining.split(separator: " ", omittingEmptySubsequences: false)
        
        guard !words.isEmpty else {
            liveTranscript = target
            return
        }
        
        revealTask?.cancel()
        revealTask = Task { @MainActor in
            for word in words {
                if Task.isCancelled { break }
                
                if(liveTranscript.isEmpty) {
                    liveTranscript = String(word)
                } else {
                    liveTranscript += " " + String(word)
                }
                
                try? await Task.sleep(for: .milliseconds(50))
            }
            
            if(!Task.isCancelled && liveTranscript.count < target.count) {
                liveTranscript = target
            }
        }
    }
    
    func cancelAll() {
        isRecording = false
        recordingTask?.cancel()
        stopRecordingTask?.cancel()
        maxDurationTask?.cancel()
        revealTask?.cancel()
        liveTranscript = ""
    }

    /// Huỷ tất cả task VÀ dừng hẳn audio session (gọi stopListening).
    /// Dùng khi huỷ ghi âm giữa chừng (quiz hết giờ, rời màn) — tránh để mic engine chạy ngầm.
    func cancelAndStop() {
        cancelAll()
        Task { _ = await recordingUseCase.stopListening() }
    }
}
