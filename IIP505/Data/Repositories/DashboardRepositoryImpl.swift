//
//  DashboardRepositoryImpl.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

import Foundation
import AperoServiceKitSwift

nonisolated struct DashboardRepositoryImpl: DashboardRepository {
    private let sdk: ApeClient

    init(sdk: ApeClient) {
        self.sdk = sdk
    }

    func fetchDashboard(days: Int, period: DashboardPeriod) async throws -> Dashboard {
        let sdkPeriod: AperoServiceKitSwift.DashboardPeriod = period == .week ? .week : .month
        let dto = try await sdk.learning.dashboard(days: days, period: sdkPeriod)
        return DashboardMapper.toDomain(dto)
    }
}
