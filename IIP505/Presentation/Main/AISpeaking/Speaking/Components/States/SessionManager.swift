//
//  File.swift
//  IIP505
//
//  Created by Đoàn Quang on 23/5/26.
//

import Foundation

// Manager quản lý các state nhỏ lẻ
@MainActor
@Observable
final class SessionManager {
    private(set) var isEnded: Bool = false
    private(set) var isMascotSpeaking: Bool = false
    private(set) var turnCount: Int = 0
    private(set) var mascotTranscript: String = ""
    private(set) var userTranscript: String = ""
    private(set) var conversationId: String?
    private(set) var completedQuizIds: [String] = []
    private(set) var navigateToQuiz: Bool = false
    private(set) var collectedRecordingOutputs: [RecordingOutput] = []
    
    private var sessionStartTime: Date?
    var sessionStreamTask: Task<Void, Never>?
    
    func startSession(conversationId: String) {
        self.conversationId = conversationId
        self.sessionStartTime = Date()
        self.isEnded = false
        self.turnCount = 0
    }
    
    func endSession() {
        isEnded = true
        sessionStreamTask?.cancel()
    }
    
    func appendMascotText(_ text: String) { mascotTranscript.append(text) }
    
    func setMascotSpeaking(_ isSpeaking: Bool) { isMascotSpeaking = isSpeaking }
    
    func setMascotTranscript(_ transcript: String) { mascotTranscript = transcript }
    
    func setUserTranscript(_ transcript: String) { userTranscript = transcript }
    
    func increaseTurnCount() { turnCount += 1 }
    
    func setCompletedQuizIds(_ ids: [String]) { completedQuizIds = ids }

    /// Yêu cầu navigate sang Quiz. Idempotent — tránh trigger 2 lần.
    func requestQuizNavigation() {
        guard !navigateToQuiz else { return }
        navigateToQuiz = true
    }
    
    func addRecordingOutput(audioUrl: URL?, transcript: String) {
        let output = RecordingOutput(audioFileUrl: audioUrl, transcript: transcript)
        collectedRecordingOutputs.append(output)
    }
    
    func saveSession(usecase: RecordingUseCase) async {
        
    }
}
