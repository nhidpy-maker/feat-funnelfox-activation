//
//  HoldToTalkText.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

struct RecordView: View {
    var body: some View {
        VStack {
            ShadowedButton(
                background: Color(hex: "3EA5EF"),
                cornerRadius: 40,
                onClick: {  },
                onLongPress: { print("Recording started...") },
                onLongPressRelease: { print("Recording stopped") },
                holdingBackground: Color(hex: "3EEF5C")
            ) {
                Image("ic_micro")
            }.frame(width: 100, height: 100)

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

#Preview {
    RecordView()
}
