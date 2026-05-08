//
//  TopicRemoteDataSource.swift
//  IIP505
//
//  Created by Tran Anh Quan on 08-05-2026.
//

import Foundation

protocol TopicRemoteDataSource: Sendable {
    func fetchTopics(category: String) async throws -> [TopicDTO]
}

// MARK: - Fake implementation

// Fake data source giả lập network — trả dữ liệu cứng kèm độ trễ giả lập.
// Khi có API thật, chỉ cần thay impl này bằng implementation gọi APIClient
// trong DI container; ViewModel/Repository không cần đổi.
nonisolated struct FakeTopicRemoteDataSource: TopicRemoteDataSource {

    private static let fakeJSON: String = """
    {
      "total": 10,
      "topics": [
        {
          "id": 1,
          "title": "Naruto Shippuden",
          "imageUrl": "https://images.unsplash.com/photo-1578632767115-351597cf2477?q=80&w=800&auto=format&fit=crop",
          "status": "completed"
        },
        {
          "id": 2,
          "title": "Attack on Titan",
          "imageUrl": "https://images.unsplash.com/photo-1607604276583-eef5d076aa5f?q=80&w=800&auto=format&fit=crop",
          "status": "premium"
        },
        {
          "id": 3,
          "title": "Demon Slayer",
          "imageUrl": "https://images.unsplash.com/photo-1551269901-5c5e14c25df7?q=80&w=800&auto=format&fit=crop",
          "status": "completed"
        },
        {
          "id": 4,
          "title": "One Piece",
          "imageUrl": "https://images.unsplash.com/photo-1606639386377-105770be7be1?q=80&w=800&auto=format&fit=crop",
          "status": "premium"
        },
        {
          "id": 5,
          "title": "Jujutsu Kaisen",
          "imageUrl": "https://images.unsplash.com/photo-1578662996442-48f60103fc96?q=80&w=800&auto=format&fit=crop",
          "status": "completed"
        },
        {
          "id": 6,
          "title": "My Hero Academia",
          "imageUrl": "https://images.unsplash.com/photo-1493612276216-ee3925520721?q=80&w=800&auto=format&fit=crop",
          "status": "premium"
        },
        {
          "id": 7,
          "title": "Spy x Family",
          "imageUrl": "https://images.unsplash.com/photo-1601814933824-fd0b574dd592?q=80&w=800&auto=format&fit=crop",
          "status": "completed"
        },
        {
          "id": 8,
          "title": "Chainsaw Man",
          "imageUrl": "https://images.unsplash.com/photo-1612036782180-6f0822045d23?q=80&w=800&auto=format&fit=crop",
          "status": "premium"
        },
        {
          "id": 9,
          "title": "Bleach: TYBW",
          "imageUrl": "https://images.unsplash.com/photo-1535905557558-afc4877a26fc?q=80&w=800&auto=format&fit=crop",
          "status": "completed"
        },
        {
          "id": 10,
          "title": "Tokyo Revengers",
          "imageUrl": "https://images.unsplash.com/photo-1542736667-069246bdbc6d?q=80&w=800&auto=format&fit=crop",
          "status": "premium"
        }
      ]
    }
    """

    private let simulatedDelay: UInt64

    init(simulatedDelayNanoseconds: UInt64 = 600_000_000) {
        self.simulatedDelay = simulatedDelayNanoseconds
    }

    func fetchTopics(category: String) async throws -> [TopicDTO] {
        if simulatedDelay > 0 {
            try await Task.sleep(nanoseconds: simulatedDelay)
        }

        guard let data = Self.fakeJSON.data(using: .utf8) else {
            throw NetworkError.invalidResponse
        }

        do {
            let response = try JSONDecoder().decode(TopicListResponseDTO.self, from: data)
            return response.topics
        } catch {
            throw NetworkError.decoding(error)
        }
    }
}
