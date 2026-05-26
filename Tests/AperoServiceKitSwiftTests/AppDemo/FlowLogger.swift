import Foundation

/// Ghi log từng request/response của 1 luồng test ra file (text format).
/// Mỗi section gồm: separator + API label + REQUEST (method/url/headers/body) + RESPONSE (status/headers/body).
/// Body sẽ được pretty-print JSON nếu parse được, ngược lại in raw text.
final class FlowLogger: @unchecked Sendable {

    /// Đường dẫn file log.
    let fileURL: URL

    private let queue = DispatchQueue(label: "FlowLogger.serial")
    private var sectionCounter = 0
    private var handle: FileHandle?
    private let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    init(fileURL: URL) {
        self.fileURL = fileURL
        // Truncate + create file
        let fm = FileManager.default
        let dir = fileURL.deletingLastPathComponent()
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        fm.createFile(atPath: fileURL.path, contents: nil)
        self.handle = try? FileHandle(forWritingTo: fileURL)
        writeRaw("""
            ================================================================================
            APERO FULL-FLOW HTTP TRAFFIC LOG
            Started at: \(isoFormatter.string(from: Date()))
            File: \(fileURL.path)
            ================================================================================


            """)
    }

    /// Đóng file (gọi cuối test).
    func close() {
        queue.sync {
            writeRaw_locked("""

                ================================================================================
                END OF LOG  (\(isoFormatter.string(from: Date())))
                Total sections: \(sectionCounter)
                ================================================================================

                """)
            try? handle?.close()
            handle = nil
        }
    }

    /// Ghi 1 section đầy đủ (request + response).
    func logSection(
        apiLabel: String,
        method: String,
        url: String,
        requestHeaders: [String: String],
        requestBody: Data?,
        responseStatus: Int?,
        responseHeaders: [String: String],
        responseBody: Data?,
        responseError: String? = nil,
        durationMs: Int? = nil
    ) {
        queue.sync {
            sectionCounter += 1
            let n = sectionCounter
            var s = ""
            s += "================================================================================\n"
            s += "[#\(String(format: "%02d", n))] \(apiLabel)\n"
            s += "    \(method) \(url)\n"
            if let durationMs {
                s += "    duration: \(durationMs) ms\n"
            }
            s += "================================================================================\n"
            s += ">>> REQUEST\n"
            s += "Headers:\n"
            s += formatHeaders(requestHeaders)
            s += "Body:\n"
            s += formatBody(requestBody)
            s += "\n"

            s += "<<< RESPONSE\n"
            if let responseStatus {
                s += "Status: \(responseStatus)\n"
            }
            if let responseError {
                s += "ERROR: \(responseError)\n"
            }
            s += "Headers:\n"
            s += formatHeaders(responseHeaders)
            s += "Body:\n"
            s += formatBody(responseBody)
            s += "\n\n"

            writeRaw_locked(s)
        }
    }

    /// Note / chú thích (cho các event SSE đã parse, hoặc cột mốc trong test).
    func note(_ text: String) {
        queue.sync {
            writeRaw_locked("--- NOTE: \(text)\n")
        }
    }

    // MARK: - Private

    private func writeRaw(_ s: String) {
        queue.sync { writeRaw_locked(s) }
    }

    private func writeRaw_locked(_ s: String) {
        guard let data = s.data(using: .utf8) else { return }
        try? handle?.write(contentsOf: data)
    }

    private func formatHeaders(_ headers: [String: String]) -> String {
        if headers.isEmpty { return "  (none)\n" }
        return headers
            .sorted { $0.key.lowercased() < $1.key.lowercased() }
            .map { "  \($0.key): \($0.value)" }
            .joined(separator: "\n") + "\n"
    }

    private func formatBody(_ data: Data?) -> String {
        guard let data, !data.isEmpty else { return "  (empty)\n" }
        // Try JSON pretty-print
        if let obj = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]),
           let pretty = try? JSONSerialization.data(
            withJSONObject: obj,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
           ),
           let str = String(data: pretty, encoding: .utf8) {
            return str
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { "  \($0)" }
                .joined(separator: "\n") + "\n"
        }
        // Else: raw utf8 (good for SSE `data: ...` lines)
        if let str = String(data: data, encoding: .utf8) {
            return str
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { "  \($0)" }
                .joined(separator: "\n") + "\n"
        }
        return "  <binary \(data.count) bytes>\n"
    }
}

/// Map URL path + method → human-readable API label.
enum APILabel {
    static func of(method: String, url: URL) -> String {
        var path = url.path
        if let r = path.range(of: "/api/v1/") { path = String(path[r.upperBound...]) }
        else if path.hasPrefix("/") { path.removeFirst() }
        let c = path.split(separator: "/").map(String.init)
        let m = method.uppercased()

        // Match theo (method, prefix + suffix). Index biến (`_`) bỏ qua.
        if m == "POST", c == ["auth", "login"]            { return "AUTH_LOGIN" }
        if m == "POST", c == ["auth", "refresh"]          { return "AUTH_REFRESH" }
        if m == "GET",  c == ["auth", "me"]               { return "AUTH_ME" }
        if m == "POST", c == ["auth", "logout"]           { return "AUTH_LOGOUT" }
        if m == "POST", c == ["learning", "onboarding"]   { return "LEARNING_ONBOARDING" }
        if m == "GET",  c == ["learning", "lessons"]      { return "LEARNING_LIST_LESSONS" }
        if m == "GET",  c == ["learning", "current-lesson"] { return "LEARNING_CURRENT_LESSON" }
        if m == "GET",  c == ["learning", "lesson-stats"] { return "LEARNING_LESSON_STATS" }
        if m == "GET",  c == ["learning", "dashboard"]    { return "LEARNING_DASHBOARD" }
        if m == "POST", c == ["conversations"]            { return "CREATE_CONVERSATION" }

        // Patterns có placeholder
        if m == "GET",  c.count == 3, c[0] == "learning", c[1] == "lessons"
        { return "LEARNING_LESSON_DETAIL" }
        if m == "GET",  c.count == 4, c[0] == "learning", c[1] == "lessons", c[3] == "scores"
        { return "LEARNING_LESSON_SCORE_HISTORY" }
        if m == "GET",  c.count == 3, c[0] == "conversations", c[2] == "messages"
        { return "LIST_MESSAGES" }
        if m == "POST", c.count == 3, c[0] == "learning", c[1] == "session"
        { return "SSE_STREAM_SESSION" }
        if m == "GET",  c.count == 4, c[0] == "learning", c[1] == "session", c[3] == "quizzes"
        { return "QUIZ_LIST" }
        if m == "GET",  c.count == 5, c[0] == "learning", c[1] == "session", c[3] == "quizzes"
        { return "QUIZ_DETAIL" }
        if m == "POST", c.count == 4, c[0] == "learning", c[1] == "session", c[3] == "quiz-eval"
        { return "QUIZ_EVAL" }
        if m == "POST", c.count == 4, c[0] == "learning", c[1] == "session", c[3] == "score"
        { return "SCORE_LESSON" }

        return "\(m) /\(path)"
    }
}
