//
//  TokenStorage.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//

import Security
import Foundation
import OSLog

enum TokenStorage {

    struct Tokens: Sendable {
        let accessToken: String
        let refreshToken: String
    }

    private static let service = "com.ailanguage.speaking.aiconversation.practice"
    private static let account = "auth_tokens"
    private static let lock = NSLock()

    @discardableResult
    static func save(access: String, refresh: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        guard !access.isEmpty, !refresh.isEmpty else {
            AppLogger.app.error("Refusing to save empty tokens")
            return false
        }

        let payload = ["a": access, "r": refresh]
        guard let data = try? JSONEncoder().encode(payload) else {
            AppLogger.app.error("Cannot encode tokens")
            return false
        }

        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        if status != errSecSuccess {
            AppLogger.app.error("Failed to save tokens: \(status)")
            return false
        }
        return true
    }

    static func load() -> Tokens? {
        lock.lock()
        defer { lock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status != errSecSuccess {
            if status != errSecItemNotFound {
                AppLogger.app.warning("Token keychain read error: \(status)")
            }
            return nil
        }

        guard let data = item as? Data,
              let dict = try? JSONDecoder().decode([String: String].self, from: data),
              let access = dict["a"], !access.isEmpty,
              let refresh = dict["r"], !refresh.isEmpty
        else {
            AppLogger.app.warning("Invalid token data in keychain")
            return nil
        }

        return Tokens(accessToken: access, refreshToken: refresh)
    }

    @discardableResult
    static func clear() -> Bool {
        lock.lock()
        defer { lock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}
