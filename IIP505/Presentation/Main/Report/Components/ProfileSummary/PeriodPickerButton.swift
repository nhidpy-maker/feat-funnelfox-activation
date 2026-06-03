//
//  PeriodPickerButton.swift
//  IIP505
//
//  Created by QuangDV1 on 2/6/26.
//

import SwiftUI

@ViewBuilder
func PeriodPickerButton(
    title: String,
    isEnabled: Bool,
    action: @escaping () -> Void
) -> some View {
    Button(action: action) {
        HStack(spacing: 4) {
            Text(title)
                .font(AppFont.custom(size: 12, weight: .regular, relativeTo: .caption))
                .foregroundStyle(Color(hex: "#878787"))
                .kerning(-0.4)
            Image(systemName: "chevron.down")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color(hex: "#878787"))
        }
    }
    .buttonStyle(.plain)
    .disabled(!isEnabled)
    .opacity(isEnabled ? 1 : 0.4)
}
