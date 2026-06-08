import Foundation
import FactoryKit

@MainActor
@Observable
final class ActivationViewModel: BaseViewModel {
    private(set) var isLoading = false
    private(set) var errorMessage: String? = nil

    var emailInput: String
    let isPreFilled: Bool

    private let activateUseCase: ActivateFunnelFoxUseCase
    private let getCurrentUserUseCase: GetCurrentUserUseCase
    var onSuccess: (() -> Void)?
    var onSkip: (() -> Void)?

    init(
        prefillEmail: String?,
        activateUseCase: ActivateFunnelFoxUseCase,
        getCurrentUserUseCase: GetCurrentUserUseCase
    ) {
        self.emailInput = prefillEmail ?? ""
        self.isPreFilled = prefillEmail != nil
        self.activateUseCase = activateUseCase
        self.getCurrentUserUseCase = getCurrentUserUseCase
    }

    func activate() async {
        let email = emailInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty else {
            errorMessage = "Please enter your email address"
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            try await activateUseCase.execute(.init(email: email))
            // Refresh user profile để cập nhật pro status
            _ = try? await getCurrentUserUseCase.execute(())
            onSuccess?()
        } catch let err as ActivationError {
            errorMessage = err.errorDescription
        } catch {
            errorMessage = ActivationError.network.errorDescription
        }
        isLoading = false
    }
}
