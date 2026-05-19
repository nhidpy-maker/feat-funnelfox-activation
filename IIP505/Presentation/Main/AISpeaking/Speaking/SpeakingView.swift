//
//  SpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct SpeakingView: View {
    @State private var viewModel: SpeakingViewModel
    @State private var navigationTask: Task<Void, Never>?
    @State private var showExitConfirm: Bool = false
    @Environment(ToastManager.self) private var toast
    private let onBack: () -> Void
    private let onNavigateToQuiz: () -> Void

    init(
        viewModel: SpeakingViewModel,
        onBack: @escaping () -> Void = {},
        onNavigateToQuiz: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onBack = onBack
        self.onNavigateToQuiz = onNavigateToQuiz
    }

    var body: some View {
        ZStack {
            // Placeholder, sau thay bằng custom chatbot view
            Image("img_chatbot").resizable().scaledToFill().ignoresSafeArea()
                .edgeBlurBackground()
                .contentShape(Rectangle())
                .onTapGesture { viewModel.userDidTapScreen() }

            VStack {
                SpeakingHeaderView(
                    onBack: { showExitConfirm = true },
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
                HintView(
                    content: viewModel.hintContent,
                    isVisible: viewModel.isHintBubbleVisible,
                    onTap: { viewModel.didTapHintBubble() }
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
                            toast.show("Mission completed", type: .success)
                            scheduleQuizNavigation()
                        },
                        //                        onLongPress: { print("Recording started...") },
                        //                        onLongPressRelease: { print("Recording stopped") }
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
        .onDisappear { navigationTask?.cancel() }
        .environment(viewModel)
        .task {
            viewModel.startSession()
            viewModel.mascotDidFinishSpeaking()  // temp để chạy timer khi preview, xóa sau
        }
        .baseBottomSheet(
            isPresented: $showExitConfirm,
            title: "Leaving already?",
            subtitle: "You just started — even 2 more minutes makes a difference",
            showDragHandler: true,
            buttons: BottomSheetFunctionButtons(
                primary: BottomSheetButton(
                    title: "Keep going",
                    role: nil,
                    action: { showExitConfirm = false }
                ),
                secondary: BottomSheetButton(
                    title: "Leave anyway",
                    role: .destructive,
                    action: {
                        showExitConfirm = false
                        viewModel.confirmExit()
                        onBack()
                    }
                )
            )
        ) {
            EmptyView()
        }
    }

    //todo: Code mock để demo UI
    private func scheduleQuizNavigation() {
        navigationTask?.cancel()
        navigationTask = Task {
            let toastDuration: TimeInterval = 3
            let postToastDelay: TimeInterval = 2
            try? await Task.sleep(for: .seconds(toastDuration + postToastDelay))
            guard !Task.isCancelled else { return }
            onNavigateToQuiz()
        }
    }
}

#Preview {
    let toast = ToastManager()
    SpeakingView(viewModel: SpeakingViewModel())
        .environment(toast)
        .appToast(toast)
}
