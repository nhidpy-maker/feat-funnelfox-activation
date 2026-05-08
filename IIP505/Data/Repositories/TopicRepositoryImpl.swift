//
//  TopicRepositoryImpl.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

nonisolated struct TopicRepositoryImpl: TopicRepository {

    private let remoteDataSource: TopicRemoteDataSource

    init(remoteDataSource: TopicRemoteDataSource) {
        self.remoteDataSource = remoteDataSource
    }

    func fetchTopics(category: String) async throws -> [Topic] {
        let dtos = try await remoteDataSource.fetchTopics(category: category)
        return dtos.map { $0.toDomain() }
    }
}
