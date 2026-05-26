//
//  GetDashboardUseCase.swift
//  IIP505
//
//  Created by Veeci on 26/5/26.
//

public struct GetDashboardInput: Sendable {
    public let days: Int
    public let period: DashboardPeriod

    public init(days: Int = 30, period: DashboardPeriod = .week) {
        self.days = days
        self.period = period
    }
}

public nonisolated struct GetDashboardUseCase: UseCase {
    let repository: DashboardRepository

    public init(repository: DashboardRepository) {
        self.repository = repository
    }

    public func execute(_ input: GetDashboardInput) async throws -> Dashboard {
        try await repository.fetchDashboard(days: input.days, period: input.period)
    }
}
