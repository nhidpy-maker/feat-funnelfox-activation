//
//  ReportCoordinatorView.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit
import SwiftUI

struct ReportCoordinatorView: View {
    @Injected(\.reportRouter) private var router

    var body: some View {
        RouterView(router: router, destination: destination) {
            ReportView()
        }
    }

    private func destination(for route: ReportRoute) -> AnyView {
        switch route {
//        case .toSetting:
//        case .toLanguageSetting:
        }
        return AnyView(EmptyView())
    }
}
