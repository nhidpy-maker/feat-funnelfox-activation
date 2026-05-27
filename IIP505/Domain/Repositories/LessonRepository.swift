//
//  LessonRepository.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

public protocol LessonRepository: Sendable {
    func fetchLessons() async throws -> [Lesson]
    /// `source` is passed as a query string to `GET /v1/learning/lessons/:id`.
    /// `.explore` tells the backend to skip the LP unlock check so any lesson
    /// surfaced via the Explore tab can be opened regardless of LP progress.
    /// `.lp` (default) keeps the original LP-gated behavior.
    func fetchLessonDetail(id: String, source: ConversationSource) async throws -> LessonDetail
}
