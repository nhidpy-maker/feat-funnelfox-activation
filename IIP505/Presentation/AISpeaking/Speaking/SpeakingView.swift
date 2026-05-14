//
//  SpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct SpeakingView: View {
    //    @State private var viewModel = SpeakingViewModel()

    var body: some View {
        ZStack {
            // Placeholder, sau thay bằng custom chatbot view
            Image("img_chatbot").resizable().scaledToFill().ignoresSafeArea()

            VStack {
                SpeakingHeaderView(
                    onBack: {},
                    missionContent: .constant(
                        "Say one thing about where you're from or your background"
                    )
                )
                ConversationView(
                    type: SpeakerType.chatbot,
                    text: .constant(
                        "Oh hey — you must be the new dev! I'm Jamie, and I'm really excited to have you on board. Welcome to the madness here; it's a wild ride but a lot of fun. If you need anything or have questions, just shout. "
                    )
                )
                Spacer()
                ConversationView(
                    type: SpeakerType.user,
                    text: .constant(
                        "Hello Jamie, I'm Minh. It's really a pleasure to meet you! I've heard a lot about your work and I'm excited to collaborate. Looking forward to learning more from you and sharing ideas. Let's make this a great partnership!"
                    )
                )
            }
            .padding(10)
            .frame(maxWidth: windowWidth(), maxHeight: windowHeight())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    SpeakingView()
        .preferredColorScheme(.dark)
}
