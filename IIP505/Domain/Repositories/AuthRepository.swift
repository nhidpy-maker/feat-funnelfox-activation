//
//  AuthRepository.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//

public protocol AuthRepository: Sendable {
    func login() async throws -> AuthSession
    func getWeeklyTarget() async throws -> WeeklyTarget
}
