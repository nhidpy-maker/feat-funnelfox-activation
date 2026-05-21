//
//  UseCaseModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import Foundation
import FactoryKit

extension Container {
    var getContextConversationUseCase: Factory<GetContextConversationUsecase> {
        self { GetContextConversationUsecase(repository: self.contextConversationRepository()) }
    }

    var getLessonsUseCase: Factory<GetLessonsUseCase> {
        self { GetLessonsUseCase(repository: self.lessonRepository()) }
    }
}

@MainActor
extension Container {
    var speakingUseCase: Factory<any SpeakingUseCase> {
        self {
            SpeakingUseCaseImpl(sttRepo: self.sttRepository(), ttsRepo: self.ttsRepository())
        }
    }
}
