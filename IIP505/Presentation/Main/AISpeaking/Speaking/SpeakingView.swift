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
    @StateObject private var mascotController = MascotGLBController()
    @StateObject private var lipsyncDriver: MascotLipSyncDriver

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

        let controller = MascotGLBController()
        _mascotController = StateObject(wrappedValue: controller)
        _lipsyncDriver = StateObject(
            wrappedValue: MascotLipSyncDriver(controller: controller)
        )
    }

    var body: some View {
        ZStack {
            AsyncImage(
                url: URL(
                    string:
                        viewModel.lessonDetail?.scenario.backgroundImageUrl ?? ""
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
        .onChange(of: viewModel.sessionManager.completedQuizIds) { _, ids in
            if !ids.isEmpty { onNavigateToQuiz() }
        }
        .onChange(of: viewModel.sessionManager.isMascotSpeaking) {
            _,
            isSpeaking in
            mascotController.chatState = isSpeaking ? "speaking" : "idle"
            if isSpeaking {
                lipsyncDriver.startSyncing(
                    text: viewModel.sessionManager.mascotTranscript,
                    with: viewModel.audioPlayer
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
