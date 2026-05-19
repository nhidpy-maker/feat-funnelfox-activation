import Foundation

/// Parse Server-Sent Events stream từ Qwen `/chat/completions?stream=true`.
///
/// Format:
/// ```
/// data: {"id":"...","choices":[{"delta":{"content":"Hi"}}]}
///
/// data: [DONE]
/// ```
enum SSEParser {

    /// Convert raw byte stream → AsyncThrowingStream of `ChatCompletionChunk`.
    static func chunks(
        from bytes: URLSession.AsyncBytes
    ) -> AsyncThrowingStream<ChatCompletionChunk, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                let decoder = JSONDecoder()
                do {
                    for try await line in bytes.lines {
                        // SSE: each event separated by blank line, lines start with "data: "
                        guard line.hasPrefix("data:") else { continue }
                        let payload = line
                            .dropFirst("data:".count)
                            .trimmingCharacters(in: .whitespaces)

                        if payload.isEmpty { continue }
                        if payload == "[DONE]" {
                            continuation.finish()
                            return
                        }

                        guard let data = payload.data(using: .utf8) else {
                            continuation.finish(
                                throwing: QwenError.malformedStream(reason: "Non-UTF8 payload")
                            )
                            return
                        }

                        do {
                            let chunk = try decoder.decode(ChatCompletionChunk.self, from: data)
                            continuation.yield(chunk)
                        } catch {
                            continuation.finish(throwing: QwenError.decodingFailed(underlying: error))
                            return
                        }
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: QwenError.cancelled)
                } catch let urlError as URLError where urlError.code == .cancelled {
                    continuation.finish(throwing: QwenError.cancelled)
                } catch let qwenError as QwenError {
                    continuation.finish(throwing: qwenError)
                } catch {
                    continuation.finish(throwing: QwenError.transport(underlying: error))
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}
