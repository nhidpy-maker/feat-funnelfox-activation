import FactoryKit
import Foundation
import AperoServiceKitSwift
import os

// Quản lý flow của navigation toàn app: splash - onboarding - main
@MainActor
@Observable
final class AppCoordinator: BaseViewModel {
    enum Stage {
        case splash
        case onboarding
        case main
    }

    private(set) var stage: Stage = .splash
    private(set) var activationModal: ActivationContext? = nil

    struct ActivationContext: Identifiable {
        let id = UUID()
        let prefillEmail: String?
    }

    let onboardingProfile = UserProfile.shared

    func presentActivation(email: String?) {
        activationModal = ActivationContext(prefillEmail: email)
    }

    func dismissActivation() {
        activationModal = nil
    }

    func handleActivationSuccess() {
        dismissActivation()
        if onboardingProfile.onboarded {
            // Đã OB: ở lại main, pro status đã refresh trong ActivationViewModel
        } else {
            // Chưa OB: vào onboarding (paywall tự skip vì isPro = true)
            stage = .onboarding
        }
    }

    func start() async {
        async let minDelay: Void =
            (try? await Task.sleep(for: .seconds(1.5))) ?? ()
        // Small delay so the UIKit window is fully ready before presenting the ATT dialog.
        // Without this, iOS silently rejects the dialog and returns notDetermined immediately.
        try? await Task.sleep(for: .milliseconds(500))
        await AdjustManager.shared.requestAttAndWait()
        await silentLogin()
        _ = await minDelay
        stage = onboardingProfile.onboarded ? .main : .onboarding

        // Deferred deeplink: present activation sau khi app đã ở stage ổn định
        if let deferred = DeeplinkHandler.shared.consumeDeferredIntent() {
            if case .funnelfoxActivation(let email) = deferred {
                presentActivation(email: email)
            }
        }
    }

    func finishOnboarding() {
        stage = .main
    }

    // Auto-login ngầm trong splash để có token cho các call về sau.
    // Ưu tiên token đã persist trong Keychain — chỉ gọi /auth/login khi
    // chưa có token nào (lần đầu cài app hoặc sau khi refresh fail).
    private func silentLogin() async {
        let container = Container.shared

        if let cached = TokenStorage.load() {
            await container.tokenStore().update(
                access: cached.accessToken,
                refresh: cached.refreshToken
            )
            AppLogger.network.info("Restored tokens from Keychain — skipping login")
            return
        }

        do {
            _ = try await container.loginUseCase().execute()
        } catch {
            AppLogger.network.error(
                "Silent login failed: \(String(describing: error), privacy: .public)"
            )
        }
    }

}
