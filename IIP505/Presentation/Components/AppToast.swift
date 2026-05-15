//
//  AppToast.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

struct AppToast: View {
    let model: ToastModel

    var body: some View {
        HStack(spacing: 10) {
            Image(model.type.icon)
            Text(model.message)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Color(hex: "F5F5F5"))
                .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 2, )
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(model.type.backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    model.type.borderColor,
                    lineWidth: 1
                )
        )
        .shadow(color: model.type.dropShadowColor, radius: 8, x: 0, y: 4)
        .blur(radius: 0.2)

    }
}

#Preview("Info toast") {
    AppToast(model: ToastModel(message: "Your mission moment!", type: .info))
}
#Preview("Warning toast") {
    AppToast(
        model: ToastModel(
            message: "Speech not recogized. Please try again",
            type: .warning
        )
    )
}
#Preview("Success toast") {
    AppToast(model: ToastModel(message: "Mission 1 completed", type: .success))
}
