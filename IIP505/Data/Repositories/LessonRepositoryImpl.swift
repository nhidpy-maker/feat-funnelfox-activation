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

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func fetchLessons() async throws -> [Lesson] {
        let dtos = try await sdk.learning.listLessons(page: 1, limit: 10)
        return dtos.data.map(LessonMapper.toDomain)
    }

    func fetchLessonDetail(id: String) async throws -> LessonDetail {
        let dto = try await sdk.learning.lessonDetail(id: id)
        return LessonMapper.detailToDomain(dto)
    }
}
