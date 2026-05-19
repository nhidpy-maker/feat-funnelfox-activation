//
//  LessonRepository.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

public protocol LessonRepository: Sendable {
    func fetchLessons() async throws -> [Lesson]
}
