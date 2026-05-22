//
//  DeviceIdProvider.swift
//  IIP505
//
//  Created by Dux Nham on 22/5/26.
//
import Security
import Foundation
import OSLog

enum DeviceIdProvider {

    private static let service = "com.ailanguage.speaking.aiconversation.practice"
    private static let account = "device_id"
    private static let lock = NSLock()

    static func getDeviceId() -> String {
        lock.lock()
        defer { lock.unlock() }

        // Read from keychain
        if let id = read(), !id.isEmpty {
            print("\(id)")
            return id
        }

        // If empty, create NEW id
        let newId = UUID().uuidString

        // Save
        if save(newId) {
            AppLogger.app.info("Device ID saved successfully")
        } else {
            AppLogger.app.warning("Failed to save Device ID to Keychain — using in-memory fallback")
        }

        return newId
    }

    private static func read() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status != errSecSuccess {
            if status == errSecInteractionNotAllowed {
                AppLogger.app.warning("Keychain not available — device may be locked")
            } else if status != errSecItemNotFound {
                AppLogger.app.warning("Keychain read error: \(status)")
            }
            return nil
        }

        guard let data = item as? Data,
              let value = String(data: data, encoding: .utf8),
              !value.isEmpty
        else {
            AppLogger.app.warning("Invalid data in Keychain")
            return nil
        }

        return value
    }

    @discardableResult
    private static func save(_ value: String) -> Bool {
        guard !value.isEmpty else {
            AppLogger.app.error("Cannot save empty Device ID")
            return false
        }

        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        guard let data = value.data(using: .utf8) else {
            AppLogger.app.error("Cannot encode Device ID")
            return false
        }

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)

        if status != errSecSuccess {
            AppLogger.app.error("Failed to save Device ID: \(status)")
            return false
        }

        return true
    }
}
