//
//  ReportCoordinatorView.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import SwiftUI

struct ReportCoordinatorView: View {
    @Injected(\.reportRouter) private var router
    @Injected(\.settingViewModel) private var settingVM
    @Environment(\.openURL) private var openURL

    var body: some View {
        RouterView(router: router, destination: destination) {
            ReportView(onSetting: { router.push(.toSetting) })
        }
    }

    private func destination(for route: ReportRoute) -> AnyView {
        switch route {
        case .toSetting:
            return AnyView(
                SettingView(
                    onBack: { router.pop() },
                    onTargetLanguage: { router.push(.toLanguageSetting(.target)) },
                    onNativeLanguage: { router.push(.toLanguageSetting(.native)) },
                    onPrivacyPolicy: { openURL(AppLinks.privacyPolicy) },
                    onTermOfService: { openURL(AppLinks.termsOfService) }
                )
            )
        case .toLanguageSetting(let type):
            let currentId = type == .target ? settingVM.targetLanguageId : settingVM.nativeLanguageId
            let vm = Container.shared.languageSettingViewModel((type, currentId))
            return AnyView(
                LanguageSettingView(
                    viewModel: vm,
                    onBack: { router.pop() },
                    onSelect: { item in
                        settingVM.selectLanguage(item, type: type)
                        router.pop()
                    }
                )
            )
        }
    }
}
