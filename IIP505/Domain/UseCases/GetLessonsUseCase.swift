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
        try await repository.fetchLessons()
    }
}
