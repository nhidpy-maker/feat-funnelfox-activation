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

    func fetchLessonDetail(id: String, source: ConversationSource) async throws -> LessonDetail {
        let dto = try await sdk.learning.lessonDetail(id: id, source: source.sdkValue)
        return LessonMapper.detailToDomain(dto)
    }
}

private extension ConversationSource {
    /// Maps our domain enum to the SDK's `LessonSource?`.
    ///
    /// LP → `nil` so the SDK skips the `?source=` query param entirely and the
    /// backend applies its normal LP-gated behavior. `.explore` → `.explore`,
    /// which the backend treats as a signal to bypass the LP unlock check
    /// (per §5.3 / §11 of the integration doc).
    var sdkValue: LessonSource? {
        switch self {
        case .lp:      return nil
        case .explore: return .explore
        }
    }
}
