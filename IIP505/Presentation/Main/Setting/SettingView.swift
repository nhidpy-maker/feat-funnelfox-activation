//
//  SettingView.swift
//  IIP505
//
//  Created by QuangDV1 on 26/5/26.
//

import FactoryKit
import SwiftUI

struct SettingView: View {
    @Injected(\.paywallGate) private var paywallGate
    @State private var viewModel = Container.shared.settingViewModel()

    let onBack: () -> Void
    let onTargetLanguage: () -> Void
    let onNativeLanguage: () -> Void
    let onPrivacyPolicy: () -> Void
    let onTermOfService: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            Image("img_background_explore")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 20) {
                BaseTopBar(
                    title: "Settings",
                    leading: {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(AppColor.textPrimary)
                        }
                    }
                )

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 16) {
                        ProPlanCardView(onGoPro: {
                            paywallGate.show(.settings)
                        })

                        SettingGroupView(
                            targetLanguage: viewModel.targetLanguage,
                            nativeLanguage: viewModel.nativeLanguage,
                            onTargetLanguage: onTargetLanguage,
                            onNativeLanguage: onNativeLanguage,
                            onPrivacyPolicy: onPrivacyPolicy,
                            onTermOfService: onTermOfService
                        )
                        
                        
                    }

                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 5)
            .safeAreaPadding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    SettingView(
        onBack: {},
        onTargetLanguage: {},
        onNativeLanguage: {},
        onPrivacyPolicy: {},
        onTermOfService: {}
    )
}
