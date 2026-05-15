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
    var path: [R] = []
    var sheet: R?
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
