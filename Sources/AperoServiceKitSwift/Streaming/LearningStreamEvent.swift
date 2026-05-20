import Foundation

/// 7 loại event SSE từ `POST /learning/session/:convId`.
///
/// Caller switch trên enum để xử lý từng loại:
/// - `streamChunk`: AI text đang stream → append vào bubble chat.
/// - `lessonTurn`: AI turn complete với metadata (bot_text, hint, flags, ...).
/// - `ttsReady`: audio đã sẵn — relative S3 key, **prepend CDN base** trước khi play.
/// - `ttsError` / `ttsTimeout`: TTS lỗi (non-fatal) → fallback text only.
/// - `streamEnd`: turn fully done. Nếu `isFinished == true` → mở quiz screen.
/// - `error`: fatal — close stream, show lỗi.
public enum LearningStreamEvent: Sendable, Equatable {
    /// AI text chunk đang stream (concatenate `content` lại với nhau).
    case streamChunk(content: String)
    /// AI turn complete với full payload (bot_text, situation, hint, flags, progress, ...).
    case lessonTurn(LessonTurnPayload)
    /// TTS audio đã ready. `audioUrl` là **relative S3 key**, caller prepend CDN base.
    case ttsReady(audioUrl: String)
    /// TTS synthesis fail (non-fatal). Fall back text only, không block UX.
    case ttsError(code: String, reason: String, retryable: Bool)
    /// TTS request timeout (non-fatal). Fall back text only.
    case ttsTimeout(code: String, reason: String, retryable: Bool)
    /// Turn fully complete. Khi `isFinished == true`, mở quiz dựa trên `selectedQuizIds`.
    case streamEnd(text: String?, audioUrl: String?, isFinished: Bool, selectedQuizIds: [String])
    /// Fatal error — close stream.
    case error(message: String)
}
