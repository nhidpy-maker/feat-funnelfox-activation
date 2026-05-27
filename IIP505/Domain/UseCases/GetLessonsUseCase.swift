//
//  GetLessonsUseCase.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

public nonisolated struct GetLessonsUseCase: UseCase {
    let repository: LessonRepository

    public init(repository: LessonRepository) {
        self.repository = repository
    }

    public func execute(_ input: Void) async throws -> [Lesson] {
        let lessons = try await repository.fetchLessons()
        return Self.window(lessons, lookahead: 2)
    }

    /// Trả về các bài từ đầu danh sách tới bài đang học (`.available`) + `lookahead` bài kế tiếp.
    /// Ví dụ đang học bài 3 (index 2), `lookahead = 2` → bài 1...5 (tổng 5 item).
    /// Nếu không có bài `.available` (đã hoàn thành hết / rỗng) thì trả nguyên danh sách.
    static func window(_ lessons: [Lesson], lookahead: Int) -> [Lesson] {
        guard let currentIndex = lessons.firstIndex(where: { $0.status == .available }) else {
            return lessons
        }
        let end = min(lessons.count, currentIndex + lookahead + 1)
        return Array(lessons.prefix(end))
    }
}
