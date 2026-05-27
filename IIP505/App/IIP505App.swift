//
//  IIP505App.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import SwiftUI
import FirebaseCore

private func _revcatSetupOnce() {
    struct Once { static var done = false }
    guard !Once.done else { return }
    Once.done = true
    Task {
        await RevenueCatManager.shared.configure(apiKey: AppSecrets.revenueCatApiKey, entitlementIdentifier: AppSecrets.revenueCatEntitlement)
    }
}

@main
struct IIP505App: App {
    @State private var toastManager = ToastManager()

    init() {
        FirebaseApp.configure()
        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: "")
        AppFont.registerCustomFonts()
        AdjustManager.shared.initialize()
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView()
                .environment(toastManager)
                .appToast(toastManager)
                .onAppear {
                    RevenueCatManager.shared.toastManager = toastManager
                    _revcatSetupOnce()
                }
                .onOpenURL { DeeplinkHandler.shared.handleOpenURL($0) }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) {
                    DeeplinkHandler.shared.handleUniversalLink($0)
                }
        }
    }
}
