//
//  SpeakingSessionRepositoryImpl.swift
//  IIP505
//
//  Created by QuangDV1 on 22/5/26.
//

import AperoServiceKitSwift
import Foundation
import os

nonisolated final class SpeakingSessionRepositoryImpl: SpeakingSessionRepository
{

    private let sdk: ApeClient

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func createConversation(lessonID: String, source: ConversationSource) async throws -> String {
        let sdkSource: AperoServiceKitSwift.ConversationSource = {
            switch source {
            case .lp:      return .lp
            case .explore: return .explore
            }
        }()
        let conversation = try await sdk.learning.createConversation(
            lessonId: lessonID,
            source: sdkSource
        )
        return conversation.id
    }

    func streamOpeningTurn(conversationId: String) -> AsyncThrowingStream<
        SpeakingSessionEvent, any Error
    > {
        makeStream(conversationId: conversationId, turn: SessionTurnRequest())
    }

    func streamUserTurn(
        conversationId: String,
        transcript: String,
        audioFileUrl: URL?
    ) -> AsyncThrowingStream<SpeakingSessionEvent, any Error> {
        AsyncThrowingStream { cont in
            Task {
                do {
                    var audioKey: String?
                    if let fileUrl = audioFileUrl {
                        // Audio upload is best-effort — when the presigned S3
                        // request fails (e.g. SignatureDoesNotMatch from infra),
                        // fall back to a text-only turn so the conversation
                        // doesn't stall on retries we can't recover from.
                        do {
                            audioKey = try await sdk.upload.uploadFile(
                                fileURL: fileUrl,
                                contentType: "audio/m4a"
                            )
                        } catch {
                            AppLogger.app.warning("Audio upload failed, falling back to textonly turn: \(error.localizedDescription, privacy: .public)")
                            audioKey = nil
                        }
                    }

                    let turn = SessionTurnRequest(
                        message: transcript,
                        audioUrl: audioKey
                    )
                    for try await event in sdk.learning.streamSession(
                        conversationId: conversationId,
                        turn: turn
                    ) {
                        cont.yield(SpeakingSessionMapper.toDomain(event))
                    }
                    cont.finish()
                } catch {
                    cont.finish(throwing: error)
                }
            }

        }
    }

    func scoreLesson(conversationId: String) async throws -> SessionScore {
        let dto = try await sdk.learning.scoreLesson(
            conversationId: conversationId
        )
        return SpeakingSessionMapper.toDomain(dto)
    }

    private func makeStream(conversationId: String, turn: SessionTurnRequest)
        -> AsyncThrowingStream<SpeakingSessionEvent, Error>
    {
        AsyncThrowingStream { cont in
            Task {
                do {
                    for try await event in sdk.learning.streamSession(
                        conversationId: conversationId,
                        turn: turn
                    ) {
                        cont.yield(SpeakingSessionMapper.toDomain(event))
                    }
                    cont.finish()
                } catch {
                    cont.finish(throwing: error)
                }
            }
        }
    }
}
