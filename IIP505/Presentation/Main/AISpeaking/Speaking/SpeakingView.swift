//
//  SpeakingView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import FactoryKit
import SwiftUI

struct SpeakingView: View {
    @State private var viewModel: SpeakingViewModel
    @State private var showExitConfirm: Bool = false
    @StateObject private var mascotController = Container.shared
        .mascotController()

    @Environment(ToastManager.self) private var toast
    private let onBack: () -> Void
    private let onNavigateToQuiz: (String) -> Void

    init(
        viewModel: SpeakingViewModel,
        onBack: @escaping () -> Void = {},
        onNavigateToQuiz: @escaping (String) -> Void = { _ in }
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onBack = onBack
        self.onNavigateToQuiz = onNavigateToQuiz
    }

    var body: some View {
        ZStack {
            AsyncImage(
                url: URL(
                    string:
                        viewModel.lessonDetail?.scenario.backgroundImageUrl
                        ?? ""
                )
            ) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .ignoresSafeArea()
                case .failure:
                    EmptyView()
                case .empty:
                    EmptyView()
                @unknown default:
                    EmptyView()
                }
            }
            .edgeBlurBackground(darkness: 0.8)

            MascotGLBView(controller: mascotController)
                .ignoresSafeArea()
                .edgeBlurBackground()
                .contentShape(Rectangle())
                .onTapGesture { viewModel.userDidTapScreen() }

            VStack {
                SpeakingHeaderView(onBack: { showExitConfirm = true })
                ConversationView(type: SpeakerType.mascot)
                HintView()
                Spacer()
                ConversationView(type: SpeakerType.user)
                RecordView()
            }
            .padding(10)
            .frame(maxWidth: windowWidth(), maxHeight: windowHeight())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(viewModel)
        .task {
            viewModel.startSession()
        }
        .onAppear {
            viewModel.onDisplayToast = { toastModel in toast.show(toastModel) }
        }
        .onChange(of: showExitConfirm) { _, isShowing in
            if isShowing {
                viewModel.pauseSession()
            } else {
                viewModel.resumeSession()
            }
        }
        .onChange(of: viewModel.sessionManager.navigateToQuiz) { _, shouldNavigate in
            guard shouldNavigate,
                  let conversationId = viewModel.sessionManager.conversationId
            else { return }
            onNavigateToQuiz(conversationId)
        }
        .onChange(of: viewModel.sessionManager.isMascotSpeaking) {
            _,
            isSpeaking in
            mascotController.chatState = isSpeaking ? "speaking" : "idle"
            if isSpeaking {
                mascotController.startLipsync(
                    text: viewModel.sessionManager.mascotTranscript,
                    audioPlayer: viewModel.audioPlayer,
                )
            }
        }
        .onChange(of: viewModel.recordingManager.isRecording) {
            _,
            isRecording in
            if isRecording {
                mascotController.chatState = "recording"
            } else {
                mascotController.chatState = "idle"
            }
        }
        .onDisappear {
            if (!viewModel.sessionManager.isEnded) { viewModel.pauseSession() }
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
