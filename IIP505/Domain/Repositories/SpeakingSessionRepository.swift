//
//  SpeakingSessionRepository.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import Foundation

protocol SpeakingSessionRepository: Sendable {
    func createConversation(lessonID: String, source: ConversationSource) async throws -> String
    func streamOpeningTurn(conversationId: String) -> AsyncThrowingStream<SpeakingSessionEvent, Error>
    func streamUserTurn(conversationId: String, transcript: String, audioFileUrl: URL?) -> AsyncThrowingStream<SpeakingSessionEvent, Error>
    func scoreLesson(conversationId: String) async throws -> SessionScore
}
