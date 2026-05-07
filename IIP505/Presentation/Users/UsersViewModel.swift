import Foundation
import Observation

@MainActor
@Observable
final class UsersViewModel: BaseViewModel {
    private(set) var state: ViewState<[User]> = .idle

    private let getUsersUseCase: GetUsersUseCase

    init(getUsersUseCase: GetUsersUseCase) {
        self.getUsersUseCase = getUsersUseCase
    }

    func loadUsers() async {
        state = .loading
        do {
            let users = try await getUsersUseCase.execute()
            state = .loaded(users)
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func retry() async {
        await loadUsers()
    }
}
