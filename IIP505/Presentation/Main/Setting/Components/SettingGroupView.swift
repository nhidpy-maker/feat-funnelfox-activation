//
//  SettingGroupView.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import SwiftUI

struct SettingGroupView: View {
    let targetLanguage: String
    let nativeLanguage: String
    let onTargetLanguage: () -> Void
    let onNativeLanguage: () -> Void
    let onPrivacyPolicy: () -> Void
    let onTermOfService: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SettingRowView(
                title: "Target Language",
                value: targetLanguage,
                onTap: onTargetLanguage
            )
            SettingRowView(
                title: "Native Language",
                value: nativeLanguage,
                onTap: onNativeLanguage
            )
            SettingRowView(
                title: "Privacy Policy",
                onTap: onPrivacyPolicy
            )
            SettingRowView(
                title: "Term of Service",
                showDivider: false,
                onTap: onTermOfService
            )
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white.opacity(0.4))
                .shadow(color: .black.opacity(0.05), radius: 14, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white, .white.opacity(0), .white],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

#Preview {
    SettingGroupView(
        targetLanguage: "English",
        nativeLanguage: "English",
        onTargetLanguage: {},
        onNativeLanguage: {},
        onPrivacyPolicy: {},
        onTermOfService: {}
    )
    .padding()
}
