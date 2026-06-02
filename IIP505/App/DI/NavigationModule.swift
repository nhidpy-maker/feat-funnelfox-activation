//
//  NavigationModule.swift
//  IIP505
//
//  Created by Đoàn Quang on 16/5/26.
//

import FactoryKit

@MainActor
extension Container {
    var appCoordinator: Factory<AppCoordinator> { self { AppCoordinator() }.shared }
    var paywallCoordinator: Factory<PaywallCoordinator> { self { PaywallCoordinator() }.shared }
    var homeRouter: Factory<Router<HomeRoute>> { self { Router() }.shared }
    var exploreRouter: Factory<Router<ExploreRoute>> { self { Router() }.shared }
    var reportRouter: Factory<Router<ReportRoute>> { self { Router() }.shared }
}
