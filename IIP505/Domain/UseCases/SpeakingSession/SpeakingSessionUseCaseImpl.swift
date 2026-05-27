//
//  SpeakingSessionUseCaseImpl.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import Foundation

nonisolated final class SpeakingSessionUseCaseImpl: SpeakingSessionUseCase {
    private let repo: any SpeakingSessionRepository

    init(repo: any SpeakingSessionRepository) {
        self.repo = repo
    }

    func createConversation(lessonId: String, source: ConversationSource) async throws -> String {
        try await repo.createConversation(lessonID: lessonId, source: source)
    }

    func streamOpeningTurn(
        conversationId: String
    ) -> AsyncThrowingStream<SpeakingSessionEvent, Error> {
        repo.streamOpeningTurn(conversationId: conversationId)
    }

    func streamUserTurn(
        conversationId: String,
        transcript: String,
        audioFileURL: URL?
    ) -> AsyncThrowingStream<SpeakingSessionEvent, Error> {
        repo.streamUserTurn(
            conversationId: conversationId,
            transcript: transcript,
            audioFileUrl: audioFileURL
        )
    }

    func scoreLesson(conversationId: String) async throws -> SessionScore {
        try await repo.scoreLesson(conversationId: conversationId)
    }
}
