//
//  SettingNavigationButton.swift
//  IIP505
//
//  Created by QuangDV1 on 25/5/26.
//

import SwiftUI

struct SettingNavigationButton: View {
    let onTap: () -> Void

    init(onTap: @escaping () -> Void) {
        self.onTap = onTap
    }

    var body: some View {
        Button(action: onTap) {
            Image("ic_setting")
                .padding(10)
                .background(
                    Circle().fill(
                        Color(hex: "4D5E6B").opacity(0.5)
                    )
                )
                .overlay {
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    .white,
                                    .white.opacity(0),
                                    .white.opacity(0.5),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing,
                            ),
                            lineWidth: 2
                        )
                }
        }
        .frame(width: 40, height: 40)

    }
}

#Preview {
    SettingNavigationButton(onTap: {})
}
