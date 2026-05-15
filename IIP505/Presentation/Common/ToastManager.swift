//
//  ToastManager.swift
//  IIP505
//
//  Created by MacMini0054 on 14/5/26.
//

import Foundation

@MainActor
@Observable
final class ToastManager {
    private(set) var currentToast: ToastModel?
    private var dismissTask: Task<Void, Never>?

    func show(_ message: String, type: ToastType, duration: TimeInterval = 3.0) {
        show(ToastModel(message: message, duration: duration, type: type))
    }

    func show(_ model: ToastModel) {
        dismissTask?.cancel()
        currentToast = model
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(model.duration))
            guard !Task.isCancelled else { return }
            self?.currentToast = nil
        }
    }

    func dismiss() {
        dismissTask?.cancel()
        dismissTask = nil
        currentToast = nil
    }
}
