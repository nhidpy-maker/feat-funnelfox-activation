public protocol ActivationRepository: Sendable {
    /// Kích hoạt subscription FunnelFox bằng email.
    /// Khi thành công, token mới đã được lưu vào Keychain + TokenStore.
    func activateWithEmail(_ email: String) async throws
}
