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
            type == .mascot
                ? viewModel.sessionManager.mascotTranscript
                : viewModel.sessionManager.userTranscript
        )
        .font(.system(size: 18, weight: .regular))
        .foregroundStyle(type.color)
        .contentTransition(.interpolate)
        .animation(
            .easeOut(duration: 0.2),
            value: type == .mascot
                ? viewModel.sessionManager.mascotTranscript
                : viewModel.userDisplayText
        )
    }
}

#Preview() {
    ConversationView(type: SpeakerType.user)
}
