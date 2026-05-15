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
    @Binding var text: String

    init(type: SpeakerType, text: Binding<String>) {
        self.type = type
        self._text = text
    }

    var body: some View {
        Text(text)
            .font(.system(size: 18, weight: .regular))
            .foregroundStyle(type.color)
    }
}

#Preview() {
    ConversationView(
        type: SpeakerType.user,
        text: .constant(
            "Oh hey — you must be the new dev! I'm Jamie, and I'm really excited to have you on board. Welcome to the madness here; it's a wild ride but a lot of fun. If you need anything or have questions, just shout. "
        )
    )
}
