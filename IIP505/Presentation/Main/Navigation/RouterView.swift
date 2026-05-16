//
//  RouterView.swift
//  IIP505
//
//  Created by MacMini0054 on 15/5/26.
//

import SwiftUI

struct RouterView<R: Routable, Root: View>: View {
    // Concept tương tự: val navController = rememberNavController()
    @State private var router = Router<R>()
    let destination: (R) -> AnyView
    let onCreate: ((Router<R>) -> Void)?
    @ViewBuilder let root: () -> Root

    init(
        destination: @escaping (R) -> AnyView,
        onCreate: ((Router<R>) -> Void)? = nil,
        @ViewBuilder root: @escaping () -> Root
    ) {
        self.destination = destination
        self.onCreate = onCreate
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
        .onAppear { onCreate?(router) }
    }
}
