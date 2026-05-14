import SwiftUI

@MainActor
@Observable
final class AppRouter {
    var path: [AppRoute] = []

    func push(_ route: AppRoute) {
        path.append(route)
    }

    func pop() {
        if !path.isEmpty { path.removeLast() }
    }

    func popToRoot() {
        path.removeAll()
    }
}

struct AppRouterView<Root: View>: View {
    @State private var router = AppRouter()
    let destination: (AppRoute) -> AnyView
    @ViewBuilder let root: () -> Root

    init(
        destination: @escaping (AppRoute) -> AnyView,
        @ViewBuilder root: @escaping () -> Root
    ) {
        self.destination = destination
        self.root = root
    }

    var body: some View {
        @Bindable var bindableRouter = router
        NavigationStack(path: $bindableRouter.path) {
            root()
                .environment(router)
                .navigationDestination(for: AppRoute.self) { destination($0) }
        }
    }
}
