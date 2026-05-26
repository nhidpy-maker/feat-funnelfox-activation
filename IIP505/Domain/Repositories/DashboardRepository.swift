//
//  DashboardRepository.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

public protocol DashboardRepository: Sendable {
    func fetchDashboard(days: Int, period: DashboardPeriod) async throws -> Dashboard
}
