//
//  HoldToTalkText.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

struct RecordView: View {
    @Environment(SpeakingViewModel.self) private var viewModel
    @State private var isPressing: Bool = false

    var body: some View {
        VStack {
            if isPressing {
                Text("Release to send")
                    .font(
                        Font.system(
                            size: 14,
                            weight: .bold,
                            design: .default
                        )
                    )
                    .foregroundStyle(Color(hex: "3EEF5C"))
                    .shadow(
                        color: Color(.black).opacity(0.35),
                        radius: 12,
                        x: 0,
                        y: 2
                    )
            }

            ShadowedButton(
                background: Color(hex: "3EA5EF"),
                cornerRadius: 40,
                onClick: {},
                onLongPress: {
                    guard !viewModel.sessionManager.isMascotSpeaking else {
                        return
                    }
                    isPressing = true
                    viewModel.userDidPressMic()
                },
                onLongPressRelease: {
                    viewModel.userDidReleaseMic()
                    isPressing = false
                },
                holdingBackground: Color(hex: "3EEF5C")
            ) {
                Image("ic_micro")
            }.frame(width: 100, height: 100)
                .opacity(viewModel.sessionManager.isMascotSpeaking ? 0.6 : 1.0)
                .disabled(viewModel.sessionManager.isMascotSpeaking)

            if !isPressing && viewModel.recordingManager.showMicLabel {
                Text("Hold to talk")
                    .font(
                        Font.system(
                            size: 14,
                            weight: .bold,
                            design: .default
                        )
                    )
                    .foregroundStyle(
                        Color(hex: "3EA5EF")
                            .setInnerShadow([
                                ShadowConfig(
                                    color: .white.opacity(0.4),
                                    radius: 3.5,
                                    x: -2.37,
                                    y: -2.37
                                ),
                                ShadowConfig(
                                    color: Color(hex: "1A90E5").opacity(0.6),
                                    radius: 5.92,
                                    x: 3.55,
                                    y: 7.11
                                ),
                                ShadowConfig(
                                    color: .white.opacity(0.5),
                                    radius: 14.21,
                                    x: -14.21,
                                    y: -9.47
                                ),
                            ])

                    )
                    .shadow(
                        color: Color(hex: "29A4FD"),
                        radius: 10,
                        x: 0,
                        y: 8
                    )
            }

        }
    }
}

//#Preview {
//    RecordView(
//        onClick: {},
//        onLongPress: {},
//        onLongPressRelease: {}
//    )
//}
