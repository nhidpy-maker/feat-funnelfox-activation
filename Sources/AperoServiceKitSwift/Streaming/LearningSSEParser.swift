import Foundation

/// Parse SSE stream từ `POST /learning/session/:convId`.
///
/// Wire format:
/// ```
/// id: 1716000000000-0
/// event: stream_chunk
/// data: {"type":"stream_chunk","stepIndex":1,"data":{"chunkType":"text","content":"Hi"}}
///
/// ```
///
/// Parser discriminator là field `type` trong JSON payload (đảm bảo nhất quán với `event:` line).
/// Event type không nhận biết → skip (forward-compat — server thêm event mới sau).
enum LearningSSEParser {

    static func events(
        from bytes: URLSession.AsyncBytes
    ) -> AsyncThrowingStream<LearningStreamEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                let decoder = JSONDecoder()
                do {
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = line
                            .dropFirst("data:".count)
                            .trimmingCharacters(in: .whitespaces)
                        if payload.isEmpty { continue }

                        guard let data = payload.data(using: .utf8) else {
                            continuation.finish(
                                throwing: ApeError.malformedStream(reason: "Non-UTF8 payload")
                            )
                            return
                        }

                        do {
                            if let event = try parse(jsonData: data, decoder: decoder) {
                                continuation.yield(event)
                            }
                        } catch let apeError as ApeError {
                            continuation.finish(throwing: apeError)
                            return
                        } catch {
                            continuation.finish(throwing: ApeError.decodingFailed(underlying: error))
                            return
                        }
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: ApeError.cancelled)
                } catch let urlError as URLError where urlError.code == .cancelled {
                    continuation.finish(throwing: ApeError.cancelled)
                } catch let apeError as ApeError {
                    continuation.finish(throwing: apeError)
                } catch {
                    continuation.finish(throwing: ApeError.transport(underlying: error))
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    /// Parse 1 JSON payload thành `LearningStreamEvent?`.
    /// Trả `nil` cho event type không biết (forward-compat).
    static func parse(
        jsonData: Data,
        decoder: JSONDecoder
    ) throws -> LearningStreamEvent? {
        struct TypeOnly: Decodable { let type: String }
        let env = try decoder.decode(TypeOnly.self, from: jsonData)

        switch env.type {
        case "stream_chunk":
            struct E: Decodable {
                struct D: Decodable { let chunkType: String?; let content: String }
                let data: D
            }
            let e = try decoder.decode(E.self, from: jsonData)
            return .streamChunk(content: e.data.content)

        case "lesson_turn":
            struct E: Decodable { let data: LessonTurnPayload }
            let e = try decoder.decode(E.self, from: jsonData)
            return .lessonTurn(e.data)

        case "tts_ready":
            struct E: Decodable {
                struct D: Decodable { let audioUrl: String }
                let data: D
            }
            let e = try decoder.decode(E.self, from: jsonData)
            return .ttsReady(audioUrl: e.data.audioUrl)

        case "tts_error":
            struct E: Decodable {
                struct D: Decodable { let code: String; let reason: String; let retryable: Bool }
                let data: D
            }
            let e = try decoder.decode(E.self, from: jsonData)
            return .ttsError(code: e.data.code, reason: e.data.reason, retryable: e.data.retryable)

        case "tts_timeout":
            struct E: Decodable {
                struct D: Decodable { let code: String; let reason: String; let retryable: Bool }
                let data: D
            }
            let e = try decoder.decode(E.self, from: jsonData)
            return .ttsTimeout(code: e.data.code, reason: e.data.reason, retryable: e.data.retryable)

        case "stream_end":
            struct E: Decodable {
                struct D: Decodable {
                    let text: String?
                    let audioUrl: String?
                    let isFinished: Bool
                    let selectedQuizIds: [String]
                    private enum CodingKeys: String, CodingKey {
                        case text, audioUrl
                        case isFinished = "is_finished"
                        case selectedQuizIds = "selected_quiz_ids"
                    }
                }
                let data: D
            }
            let e = try decoder.decode(E.self, from: jsonData)
            return .streamEnd(
                text: e.data.text,
                audioUrl: e.data.audioUrl,
                isFinished: e.data.isFinished,
                selectedQuizIds: e.data.selectedQuizIds
            )

        case "error":
            struct E: Decodable {
                struct D: Decodable { let message: String }
                let data: D
            }
            let e = try decoder.decode(E.self, from: jsonData)
            return .error(message: e.data.message)

        default:
            // Event type không nhận biết → skip (forward-compat)
            return nil
        }
    }
}
