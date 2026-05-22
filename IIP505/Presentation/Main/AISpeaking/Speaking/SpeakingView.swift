//
//  SpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

struct SpeakingView: View {
    @State private var viewModel: SpeakingViewModel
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
                    text: .constant(viewModel.botText)
                )
                HintView(
                    content: viewModel.hintContent,
                    isVisible: viewModel.isHintBubbleVisible,
                    onTap: { viewModel.didTapHintBubble() }
                )
                Spacer()
                ConversationView(
                    type: SpeakerType.user,
                    text: .constant(viewModel.userDisplayText)
                )
                RecordView(
                    onClick: {},
                    onLongPress: { viewModel.userDidStartRecording() },
                    onLongPressRelease: { viewModel.userDidStopRecording() },
                )
            }
            .padding(10)
            .frame(maxWidth: windowWidth(), maxHeight: windowHeight())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(viewModel)
        .task {
            viewModel.startSession()
        }
        .onChange(of: viewModel.completedQuizIds) { _, ids in
            if !ids.isEmpty { onNavigateToQuiz() }
        }
        .baseBottomSheet(
            isPresented: $showExitConfirm,
            title: "Leaving already?",
            subtitle:
                "You just started — even 2 more minutes makes a difference",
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
}

//#Preview {
//    let toast = ToastManager()
//    SpeakingView(viewModel: SpeakingViewModel())
//        .environment(toast)
//        .appToast(toast)
//}
