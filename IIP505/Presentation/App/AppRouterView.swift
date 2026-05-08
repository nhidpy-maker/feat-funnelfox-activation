import SwiftUI

struct AppRouterView<Root: View>: View {
    @State private var path: [AppRoute] = []
    let bottomInset: CGFloat
    @ViewBuilder let root: () -> Root

    init(
        bottomInset: CGFloat = 0,
        @ViewBuilder root: @escaping () -> Root
    ) {
        self.bottomInset = bottomInset
        self.root = root
    }

    var body: some View {
        NavigationStack(path: $path) {
            root()
                .safeAreaPadding(.bottom, bottomInset)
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
