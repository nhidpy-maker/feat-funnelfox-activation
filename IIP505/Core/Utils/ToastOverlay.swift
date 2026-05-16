//
//  ToastOverlay.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import SwiftUI

private struct ToastOverlay: ViewModifier {
    let manager: ToastManager

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let model = manager.currentToast {
                AppToast(model: model)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 10)
                    .onTapGesture {
                        manager.dismiss()
                    }
                    .onDisappear {
                        self.manager.dismiss()
                    }
            }
        }
    }
}

extension View {
    func appToast(_ manager: ToastManager) -> some View {
        modifier(ToastOverlay(manager: manager))
    }
}
