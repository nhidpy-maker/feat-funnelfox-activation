//
//  RepositoryModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit

extension Container {
    var contextConversationRepository: Factory<any ContextConversationRepository> {
        self { FakeContextConversationRepository() }
    }

    var lessonRepository: Factory<any LessonRepository> {
        self { LessonRepositoryImpl(remoteDataSource: FakeLessonRemoteDataSource()) }
    }
}
