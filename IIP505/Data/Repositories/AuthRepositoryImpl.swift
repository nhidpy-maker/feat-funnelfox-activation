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

    func reTarget(
        specificTarget: String?,
        targetCEFR: String?,
        deadlineWeeks: Int?,
        user: User
    ) async throws {
        let ob = user.onboardingData
        let req = AperoServiceKitSwift.OnboardingRequest(
            currentCEFR: AperoServiceKitSwift.CEFRLevel(rawValue: ob?.currentCEFR ?? "") ?? .A0,
            // SDK 0.1.3 siết `l1Language` thành strict enum `L1Language`
            // (vi/ja/ko/th/pt/es/fr/de/hi — không có `en` vì English là target).
            // Fallback `.vi` để khớp locale mặc định của app.
            l1Language: AperoServiceKitSwift.L1Language(rawValue: ob?.l1Language ?? "") ?? .vi,
            // todo: tạm thời fix cứng do v1 chỉ hỗ trợ tiếng anh
            targetLanguage: "en",
            userName: user.displayName ?? "Learner",
            age: user.age ?? 25,
            targetCEFR:  targetCEFR.flatMap { AperoServiceKitSwift.CEFRLevel(rawValue: $0) },
            specificTarget: specificTarget,
            deadlineWeeks:  deadlineWeeks
        )
        _ = try await sdk.learning.onboarding(req)
    }

    func updateProfile(
        displayName: String?,
        avatar: String?,
        nativeLocale: String?,
        timezone: String?,
        email: String?
    ) async throws -> User {
        let req = AperoServiceKitSwift.UpdateProfileRequest(
            displayName:  displayName,
            avatar:       avatar,
            nativeLocale: nativeLocale,
            timezone:     timezone,
            email:        email
        )
        let dto = try await sdk.auth.updateProfile(req)
        return UserMapper.toDomain(dto)
    }
}
