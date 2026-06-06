import Foundation

// MARK: - Talk Timer pause/resume (§5.4b)

/// Trạng thái talk timer của 1 conversation.
///
/// - `notStarted`: chưa bắt đầu — timer chỉ thực sự start khi user gửi message đầu tiên
///   qua `POST /session/:convId` (§5.4). Gọi `talkStart` lúc này là **no-op**.
/// - `running`: đang đếm giờ.
/// - `pending`: đã pause (sau `talkEnd`) — gửi message hoặc gọi `talkStart` sẽ resume.
/// - `expired`: hết giờ talk → FE chuyển sang phase quiz.
/// - `finished`: học xong trọn vẹn (terminal). **Không bao giờ xuất hiện** ở `talkStart`/`talkEnd`
///   vì conversation đã kết thúc nên 2 API đó trả `400 ERR100`.
/// - `unknown`: giá trị server lạ (forward-compat) — không crash decode.
public enum TalkTimerStatus: String, Codable, Sendable {
    case notStarted
    case running
    case pending
    case expired
    case finished
    case unknown

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = TalkTimerStatus(rawValue: raw) ?? .unknown
    }
}

/// Response data dùng chung cho `POST /session/:convId/talk/start` và `.../talk/end` (§5.4b).
///
/// `elapsedSec` là tổng giây đã talk thực tế (cộng dồn qua các lượt pause/resume, gồm cả lượt
/// đang chạy); `remainingSec == max(0, timeTalkSec − elapsedSec)`.
public struct TalkTimerState: Codable, Sendable, Equatable {
    /// Trạng thái timer sau khi gọi API.
    public let status: TalkTimerStatus
    /// Tổng giây cho phase talk (`lesson.timeTalk`).
    public let timeTalkSec: Int
    /// Tổng giây đã talk thực tế, cộng dồn qua các lượt.
    public let elapsedSec: Int
    /// Số giây còn lại (`timeTalkSec − elapsedSec`, tối thiểu 0).
    public let remainingSec: Int

    public init(
        status: TalkTimerStatus,
        timeTalkSec: Int,
        elapsedSec: Int,
        remainingSec: Int
    ) {
        self.status = status
        self.timeTalkSec = timeTalkSec
        self.elapsedSec = elapsedSec
        self.remainingSec = remainingSec
    }
}
