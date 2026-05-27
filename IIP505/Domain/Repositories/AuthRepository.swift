//
//  AuthRepository.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//

public protocol AuthRepository: Sendable {
    func login() async throws -> AuthSession
    func getWeeklyTarget() async throws -> WeeklyTarget
    func getCurrentUser() async throws -> User
    func reTarget(
        specificTarget: String?,
        targetCEFR: String?,
        deadlineWeeks: Int?,
        user: User
    ) async throws
    func updateProfile(
        displayName: String?,
        avatar: String?,
        nativeLocale: String?,
        timezone: String?,
        email: String?
    ) async throws -> User
}
