//
//  TargetConfirmButton.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

/// Full-width confirm button for the target editor sheet.
/// Enabled/disabled state is controlled by the caller.
struct TargetConfirmButton: View {
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Confirm")
                .font(AppFont.custom(size: 16, weight: .semibold, relativeTo: .callout))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(isEnabled
                              ? Color(hex: "3EA5EF")
                              : Color(hex: "3EA5EF").opacity(0.4))
                        .shadow(
                            color: Color(hex: "33AAFF").opacity(isEnabled ? 0.3 : 0),
                            radius: 10.5, x: 0, y: 8
                        )
                )
        }
        .disabled(!isEnabled)
        .padding(.top, 4)
    }
}
