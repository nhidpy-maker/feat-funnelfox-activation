//
//  Router.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import SwiftUI

@MainActor
@Observable
final class Router<R: Routable> {
    // Navigationstack path, tương tự như concept navbackstack bên android
    var path: [R] = []
    // Những UI hiển thị chiếm 1 phần màn hình, có thể thao tác để tắt ví dụ như bottomsheet vuốt để dismiss
    var sheet: R?
    // UI hiển thị full màn hình, có thể gọi globally toàn app, ví dụ paywall, inter, full screen native,...
    // -> Không thêm vào navigation stack
    var cover: R?

    func push(_ route: R) { path.append(route) }
    func pop() { if !path.isEmpty { path.removeLast() } }
    func popToRoot() { path.removeAll() }

    func present(_ route: R, as style: PresentationStyle = .sheet) {
        switch style {
        case .cover: cover = route
        case .sheet: sheet = route
        }
    }

    func dismiss() {
        sheet = nil
        cover = nil
    }

    @_optimize(none)
    deinit {}
}
