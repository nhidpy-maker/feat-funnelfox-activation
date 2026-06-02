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

    func push(_ route: R) { path.append(route) }
    func pop() { if !path.isEmpty { path.removeLast() } }
    func popToRoot() { path.removeAll() }

    /// Thay toàn bộ stack bằng một route duy nhất — back từ route đó sẽ về root.
    func replace(with route: R) { path = [route] }

    @_optimize(none)
    deinit {}
}
