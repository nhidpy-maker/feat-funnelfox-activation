import SwiftUI

struct AppRouterView<Root: View>: View {
    @State private var path: [AppRoute] = []
    @ViewBuilder let root: () -> Root

    var body: some View {
        NavigationStack(path: $path) {
            root()
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        EmptyView()
    }
}
