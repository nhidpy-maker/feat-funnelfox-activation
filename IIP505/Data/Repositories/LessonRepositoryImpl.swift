//
//  LessonRepositoryImpl.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//

nonisolated struct LessonRepositoryImpl: LessonRepository {

    private let remoteDataSource: LessonRemoteDataSource

    init(remoteDataSource: LessonRemoteDataSource) {
        self.remoteDataSource = remoteDataSource
    }

    func fetchLessons() async throws -> [Lesson] {
        let dtos = try await remoteDataSource.fetchLessons()
        return dtos.map { $0.toDomain() }
    }
}
