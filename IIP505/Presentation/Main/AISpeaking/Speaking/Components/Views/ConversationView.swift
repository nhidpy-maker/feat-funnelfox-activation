//
//  SpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

// View hiển thị text từ chatbot hoặc speaking của user
struct ConversationView: View {
    let type: SpeakerType
    @Environment(SpeakingViewModel.self) private var viewModel

    init(type: SpeakerType) {
        self.type = type
    }

    var body: some View {
        Text(
            type == .chatbot
                ? viewModel.sessionManager.botTranscript
                : viewModel.sessionManager.userTranscript
        )
        .font(.system(size: 18, weight: .regular))
        .foregroundStyle(type.color)
    }
}

#Preview() {
    ConversationView(type: SpeakerType.user)
}
