//
//  FeatureFlags.swift
//  IIP505
//
//  Seam đọc remote feature-flag (Firebase Remote Config) với in-app default.
//  Theo mẫu seam của `RemoteConfigFetcher` ở Onboarding — tách protocol để test
//  được mà không cần Firebase project, và để feature "fail-safe về default".
//

import Foundation
import FirebaseCore
import FirebaseRemoteConfig

/// Các cờ remote bật/tắt feature. `rawValue` = key trên Remote Config.
enum FeatureFlag: String, CaseIterable {
    /// Bật/tắt overlay ăn mừng khi về Home vừa đạt checkpoint (Home v2).
    /// Tắt → fallback v1 (chỉ bong bóng tĩnh trên path). Nhóm flag `feature.gamification`.
    case homeCheckpointCelebration = "home_checkpoint_celebration"

    /// Giá trị mặc định khi chưa fetch được / Firebase chưa cấu hình.
    var defaultValue: Bool {
        switch self {
        case .homeCheckpointCelebration: return true
        }
    }
}

/// Đọc trạng thái một `FeatureFlag`. Resolve `.singleton` từ DI (`ServiceModule`).
protocol FeatureFlagProviding: Sendable {
    func isEnabled(_ flag: FeatureFlag) -> Bool
}

/// Provider thật, đọc từ Firebase Remote Config.
///
/// - Đăng ký in-app defaults một lần (để giá trị có sẵn ngay cả trước khi fetch xong).
/// - Nếu Firebase chưa `configure()` → trả về `flag.defaultValue` (không crash; Obj-C
///   exception `FIRAppNotConfigured` không bắt được bằng try/catch nên phải guard up-front,
///   giống `FirebaseRemoteConfigFetcher`).
/// - Nếu RC trả về source `.static` (chưa có remote/default) → dùng `flag.defaultValue`.
struct FirebaseFeatureFlagProvider: FeatureFlagProviding {

    init() {
        guard FirebaseApp.app() != nil else { return }
        let defaults = Dictionary(
            uniqueKeysWithValues: FeatureFlag.allCases.map { ($0.rawValue, $0.defaultValue as NSObject) }
        )
        RemoteConfig.remoteConfig().setDefaults(defaults)
    }

    func isEnabled(_ flag: FeatureFlag) -> Bool {
        guard FirebaseApp.app() != nil else { return flag.defaultValue }
        let value = RemoteConfig.remoteConfig()[flag.rawValue]
        // `.static` = chưa có giá trị remote lẫn default đã set → fallback default của ta.
        guard value.source != .static else { return flag.defaultValue }
        return value.boolValue
    }
}
