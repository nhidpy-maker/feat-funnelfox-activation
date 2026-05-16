//
//  RouterView.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import SwiftUI

struct RouterView<R: Routable, Root: View>: View {
    // Concept tương tự: val navController = rememberNavController()
    @Bindable var router = Router<R>()
    let destination: (R) -> AnyView
    @ViewBuilder let root: () -> Root

    init(
        router: Router<R>,
        destination: @escaping (R) -> AnyView,
        @ViewBuilder root: @escaping () -> Root
    ) {
        self.router = router
        self.destination = destination
        self.root = root
    }

    var body: some View {
        @Bindable var bindable = router
        NavigationStack(path: $bindable.path) {
            root()
                .environment(router)
                .navigationDestination(for: R.self) { route in
                    destination(route)
                        .toolbar(.hidden, for: .tabBar)
                }
        }
        .sheet(item: $bindable.sheet) { destination($0) }
        .fullScreenCover(item: $bindable.cover) { destination($0) }
    }
}
