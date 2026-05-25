//
//  SpeakingHeaderView.swift
//  IIP505
//
//  Created by MacMini0054 on 11/5/26.
//

import SwiftUI

// Nút close + counter
struct SpeakingHeaderView: View {
    @Environment(SpeakingViewModel.self) private var speakingViewModel

    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .center) {
            HStack {
                if speakingViewModel.controlManager.areControlsVisible {
                    LiquidGlassContainer {
                        Button(action: onBack) {
                            Image(systemName: "xmark")
                                .font(.system(size: 20, weight: .light))
                                .foregroundStyle(Color(hex: "E9E9E9"))
                        }
                    }
                    .transition(.opacity)
                }
                Spacer()

                CountdownTimerView(
                    totalDuration: speakingViewModel.level.talkDurationInSec,
                    isRunning: !speakingViewModel.timerManager.isPaused,
                    remainingSeconds: speakingViewModel.timerManager.remainingSeconds
                ) {
                    print("Finished")
                    speakingViewModel.tapFinishEarly()
                }
                .opacity(
                    (speakingViewModel.timerManager.displayMode != .hidden
                        && speakingViewModel.controlManager.areControlsVisible)
                        ? 1.0 : 0.0
                )
                .animation(
                    .easeInOut(duration: 0.25),
                    value: speakingViewModel.controlManager.areControlsVisible
                )

            }
            .animation(
                .easeInOut(duration: 0.25),
                value: speakingViewModel.controlManager.areControlsVisible
            )
        }.frame(maxWidth: .infinity)
    }
}

//
//#Preview() {
//    let vm = SpeakingViewModel()
//    vm.startSession()
//    vm.mascotDidFinishSpeaking()
//    return SpeakingHeaderView(
//        onBack: {},
//        missionContent: .constant(
//            "Say one thing about where you're from or your background"
//        )
//    ).environment(vm)
//}
