//
//  SpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct SpeakingView: View {
    //    @State private var viewModel = SpeakingViewModel()
    @Environment(ToastManager.self) private var toast

    var body: some View {
        ZStack {
            // Placeholder, sau thay bằng custom chatbot view
            Image("img_chatbot").resizable().scaledToFill().ignoresSafeArea()
                .edgeBlurBackground()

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
                TipView(
                    tipContent: .constant(
                        "Try: Nice to meet you too, Jamie."
                    )
                )
                Spacer()
                ConversationView(
                    type: SpeakerType.user,
                    text: .constant(
                        "Hello Jamie, I'm Minh. It's really a pleasure to meet you! I've heard a lot about your work and I'm excited to collaborate. Looking forward to learning more from you and sharing ideas. Let's make this a great partnership!"
                    )
                )
                VStack {
                    ShadowedButton(
                        background: Color(hex: "3EA5EF"),
                        cornerRadius: 40,
                        onClick: {
                            toast.show("Saved successfully", type: .success)
                        },
                        onLongPress: { print("Recording started...") },
                        onLongPressRelease: { print("Recording stopped") }
                    ) {
                        Image("ic_micro")
                    }.frame(width: 100, height: 100)

                    HoldToTalkText()
                }
            }
            .padding(10)
            .frame(maxWidth: windowWidth(), maxHeight: windowHeight())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    let toast = ToastManager()
    SpeakingView()
        .environment(toast)
        .appToast(toast)
        .preferredColorScheme(.dark)
}
