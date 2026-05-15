//
//  ReportSceneDIContainer.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import Foundation
import SwiftUI

@MainActor
final class ReportSceneDIContainer {
    /// Captured by RouterView's onCreate so destination(for:) can push from
    /// outside the view (advance flows, deep links, etc.).
    weak var router: Router<ReportRoute>?

    init() {}

    func makeReportView() -> ReportView {
        ReportView()
    }

    func destination(for route: ReportRoute) -> AnyView {
        switch route {
        case .toChildScreen:
            return AnyView(Text("Report child screen (stub)"))
        }
    }
}
