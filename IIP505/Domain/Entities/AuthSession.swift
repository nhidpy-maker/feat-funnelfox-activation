//
//  AuthSession.swift
//  IIP505
//
//  Created by Dux Nham on 21/5/26.
//
import Foundation

public nonisolated struct AuthSession: Sendable, Hashable {
    public let user: User
    public let accessToken: String
    public let refreshToken: String

    public init(user: User, accessToken: String, refreshToken: String) {
        self.user = user
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
}
