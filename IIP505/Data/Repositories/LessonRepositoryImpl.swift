//
//  LessonRepositoryImpl.swift
//  IIP505
//
//  Created by Dux Nham on 19/5/26.
//
import Foundation
import AperoServiceKitSwift

nonisolated struct LessonRepositoryImpl: LessonRepository {

    private let sdk: ApeClient

    /// Lấy đủ bài trong 1 page để UseCase dựng được window quanh bài đang học.
    private let fetchLimit = 50

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func fetchLessons() async throws -> [Lesson] {
        let dtos = try await sdk.learning.listLessons(page: 1, limit: fetchLimit)
        return dtos.data.map(LessonMapper.toDomain)
    }

    func fetchLessonDetail(id: String) async throws -> LessonDetail {
        let dto = try await sdk.learning.lessonDetail(id: id)
        return LessonMapper.detailToDomain(dto)
    }
}
