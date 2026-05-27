//
//  HoldToTalkMicButton.swift
//  IIP505
//

import SwiftUI

/// Nút mic giữ-để-nói dùng chung cho Speaking và Quiz.
/// Bọc `ShadowedButton` (pulse ring/aura/breathing) + nhãn "Hold to talk"/"Release to send"
/// để đảm bảo UI/animation đồng nhất giữa các màn.
struct HoldToTalkMicButton: View {
    var background: Color = Color(hex: "3EA5EF")
    var holdingBackground: Color = Color(hex: "3EEF5C")
    /// Hiển thị nhãn "Hold to talk" khi rảnh (thường tắt sau khi user đã quen thao tác).
    var showHoldLabel: Bool = true
    var isDisabled: Bool = false
    let onPress: () -> Void
    let onRelease: () -> Void

    @State private var isPressing: Bool = false

    var body: some View {
        VStack {
            if isPressing {
                Text("Release to send")
                    .font(Font.system(size: 14, weight: .bold, design: .default))
                    .foregroundStyle(holdingBackground)
                    .shadow(
                        color: Color(.black).opacity(0.35),
                        radius: 12,
                        x: 0,
                        y: 2
                    )
            }

            ShadowedButton(
                background: background,
                cornerRadius: 40,
                onClick: {},
                onLongPress: {
                    // Guard trong callback: .disabled() không chặn được DragGesture
                    // mà ShadowedButton dùng cho long-press.
                    guard !isDisabled else { return }
                    isPressing = true
                    onPress()
                },
                onLongPressRelease: {
                    isPressing = false
                    onRelease()
                },
                holdingBackground: holdingBackground
            ) {
                Image("ic_micro")
            }
            .frame(width: 100, height: 100)
            .opacity(isDisabled ? 0.6 : 1.0)
            // Disable mid-press: gesture onEnded có thể không fire → reset cờ thủ công.
            .onChange(of: isDisabled) { _, nowDisabled in
                if nowDisabled { isPressing = false }
            }

            if !isPressing && showHoldLabel {
                Text("Hold to talk")
                    .font(Font.system(size: 14, weight: .bold, design: .default))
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
