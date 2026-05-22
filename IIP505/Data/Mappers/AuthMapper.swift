//
//  AuthMapper.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation
import AperoServiceKitSwift

nonisolated enum AuthMapper {
    static func toDomain(_ dto: LoginResponse) -> AuthSession {
        AuthSession(
            user: UserMapper.toDomain(dto.user),
            accessToken: dto.accessToken,
            refreshToken: dto.refreshToken
        )
    }
}
