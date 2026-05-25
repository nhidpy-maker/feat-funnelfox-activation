//
//  IIP505App.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import SwiftUI
import FirebaseCore
import RevenueCat

@main
struct IIP505App: App {
    @State private var toastManager = ToastManager()

    init() {
        FirebaseApp.configure()
        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: Secrets.revenueCatAPIKey)
        AppFont.registerCustomFonts()
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView()
                .environment(toastManager)
                .appToast(toastManager)
        }
    }
}
