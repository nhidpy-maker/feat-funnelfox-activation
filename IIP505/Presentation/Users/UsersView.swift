import SwiftUI

struct UsersView: View {
    @State private var viewModel: UsersViewModel

    init(viewModel: UsersViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            UsersContentView(
                state: viewModel.state,
                onLoad: { await viewModel.loadUsers() },
                onRetry: { await viewModel.retry() }
            )
            .navigationTitle("Users")
        }
    }
}

struct UsersContentView: View {
    let state: ViewState<[User]>
    let onLoad: () async -> Void
    let onRetry: () async -> Void

    var body: some View {
        switch state {
        case .idle:
            AppButton(action: {
                Task { await onLoad() }
            }, title: "Load Users")
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .loading:
            ProgressView("Đang tải...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .loaded(let users):
            List(users) { user in
                ItemUserContentView(name: user.name, email: user.email)
            }
            .refreshable { await onLoad() }

        case .error(let message):
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.largeTitle)
                    .foregroundStyle(.orange)
                Text(message).multilineTextAlignment(.center)
                AppButton(action: {
                    Task { await onRetry() }
                }, title: "Thử lại")
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct ItemUserContentView: View {
    let name: String
    let email: String
    var body: some View {
        HStack(alignment: VerticalAlignment.center) {
            VStack(alignment: HorizontalAlignment.leading, spacing: 8){
                Text(name).font(.headline)
                Text(email).font(.caption)
            }
            
            Spacer()
            
            Label("More", systemImage: "chevron.right")
                .labelStyle(.iconOnly)
                .foregroundStyle(.black)
        }
    }
}

#Preview {
    ItemUserContentView(name: "Nguyễn Văn A", email: "nguyenvanA@gmail.com")
}
