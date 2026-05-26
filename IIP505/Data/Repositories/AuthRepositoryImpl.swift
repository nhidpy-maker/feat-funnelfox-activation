//
//  AuthRepositoryImpl.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation
import AperoServiceKitSwift
import os

nonisolated struct AuthRepositoryImpl: AuthRepository {
    private let sdk: ApeClient
    private let tokenStore: TokenStore

    init(sdk: ApeClient, tokenStore: TokenStore) {
        self.sdk = sdk
        self.tokenStore = tokenStore
    }

    func login() async throws -> AuthSession {
        let deviceId = DeviceIdProvider.getDeviceId()
        let response = try await sdk.auth.login(deviceId: deviceId)
        print("Device id: \(deviceId)")
        await tokenStore.update(access: response.accessToken, refresh: response.refreshToken)
        TokenStorage.save(access: response.accessToken, refresh: response.refreshToken)
        return AuthMapper.toDomain(response)
    }

    func getWeeklyTarget() async throws -> WeeklyTarget {
        let dto = try await sdk.auth.me()
        return UserMapper.toWeeklyTarget(dto)
    }

    func getCurrentUser() async throws -> User {
        let dto = try await sdk.auth.me()
        return UserMapper.toDomain(dto)
    }
}
