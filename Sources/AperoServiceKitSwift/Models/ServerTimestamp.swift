import Foundation

/// Response của `GET /api/timestamp` (spec §9.5).
/// SDK dùng cho `ApeClient.serverTimestamp()` để caller có thể đọc cả ISO string + epoch ms.
public struct ServerTimestamp: Sendable, Codable, Equatable {

    /// Unix milliseconds (13 chữ số) — dùng cho header `x-api-timestamp`.
    public let timestamp: Int64

    /// ISO-8601 string (vd `"2025-01-15T10:30:45.123Z"`) — tiện cho log/debug.
    public let timestampIso: String

    public init(timestamp: Int64, timestampIso: String) {
        self.timestamp = timestamp
        self.timestampIso = timestampIso
    }
}
