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
    @State private var toastManager = ToastManager()
    

    init() {
        AppFont.registerCustomFonts()
    }

    var body: some Scene {
        WindowGroup {
            appDIContainer.makeAppCoordinatorView()
                .environment(toastManager)
                .appToast(toastManager)
        }
    }
}
