//
//  IIP505App.swift
//  IIP505
//
//  Created by Tran Anh Quan on 06-05-2026.
//

import SwiftUI

@main
struct IIP505App: App {
    private let appDIContainer = AppDIContainer()

    init() {
        AppFont.registerCustomFonts()
    }

    var body: some Scene {
        WindowGroup {
            appDIContainer.makeAppCoordinatorView()
                .environment(appDIContainer.toastManager)
                .appToast(appDIContainer.toastManager)
        }
    }
}
