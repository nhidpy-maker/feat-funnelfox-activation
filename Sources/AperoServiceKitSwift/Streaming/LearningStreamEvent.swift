import Foundation

/// 7 loại event SSE từ `POST /learning/session/:convId` (API v2).
///
/// Caller switch trên enum để xử lý từng loại:
/// - `streamChunk`: AI text đang stream → append vào bubble chat.
/// - `lessonTurn`: AI turn complete với metadata (`botText`, `hint`, `flags`, ...).
/// - `ttsReady`: audio đã sẵn — **full HTTPS URL**, dùng trực tiếp.
/// - `ttsError` / `ttsTimeout`: TTS lỗi (non-fatal) → fallback text only.
/// - `streamEnd`: turn fully done. Nếu `isFinished == true` → mở quiz screen.
///   `reason == "timeout"` khi lesson kết thúc do `timeTalk` hết hạn.
/// - `error`: fatal — close stream, show lỗi.
public enum LearningStreamEvent: Sendable, Equatable {
    /// AI text chunk đang stream (concatenate `content` lại với nhau).
    case streamChunk(content: String)
    /// AI turn complete với full payload (`botText`, `situation`, `hint`, `flags`, `progress`, ...).
    case lessonTurn(LessonTurnPayload)
    /// TTS audio đã ready. `audioUrl` là **full HTTPS URL** (API v2), dùng trực tiếp.
    case ttsReady(audioUrl: String)
    /// TTS synthesis fail (non-fatal). Fall back text only, không block UX.
    case ttsError(code: String, reason: String, retryable: Bool)
    /// TTS request timeout (non-fatal). Fall back text only.
    case ttsTimeout(code: String, reason: String, retryable: Bool)
    /// Turn fully complete. Khi `isFinished == true`, mở quiz dựa trên `selectedQuizIds`.
    /// `audioUrl` là **full HTTPS URL**. `reason == "timeout"` báo lesson hết giờ `timeTalk`.
    case streamEnd(
        text: String?,
        audioUrl: String?,
        isFinished: Bool,
        selectedQuizIds: [String],
        reason: String?
    )
    /// Fatal error — close stream.
    case error(message: String)
}
