//
//  ExploreCoordinatorView.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import SwiftUI

struct ExploreCoordinatorView: View {
    @Injected(\.exploreRouter) private var router

    var body: some View {
        RouterView(router: router, destination: destination) {
            ExploreView()
        }
    }

    private func destination(for route: ExploreRoute) -> AnyView {
        switch route {
            default:
            AnyView(EmptyView())
        }
    }
}
