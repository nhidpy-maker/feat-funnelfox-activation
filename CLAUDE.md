# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

iOS app `IIP505` — SwiftUI + Swift Concurrency, iOS 26.2 deployment target, Swift 5.0. Uses `dummyjson.com` as the backend. There are no third-party package dependencies; everything builds against the standard Apple SDKs.

## Build / Run / Test

There is no Swift Package or test target — this is a pure Xcode project (`IIP505.xcodeproj`). Use `xcodebuild` from the repo root:

```bash
# Build for the simulator
xcodebuild -project IIP505.xcodeproj -scheme IIP505 -destination 'platform=iOS Simulator,name=iPhone 16' build

# Clean
xcodebuild -project IIP505.xcodeproj -scheme IIP505 clean

# Run tests (no test target currently exists — this will fail until one is added)
xcodebuild -project IIP505.xcodeproj -scheme IIP505 -destination 'platform=iOS Simulator,name=iPhone 16' test
```

For day-to-day work the user typically runs `Cmd+R` / `Cmd+B` / `Cmd+U` from Xcode (see `IIP505/doc/xcode-shortcuts.md`).

## Architecture

Clean Architecture with strict one-way dependencies: **Presentation → Domain ← Data**, wired together by **App/DI**. Source layout under `IIP505/`:

```
App/                  IIP505App.swift (entry point), DI/
Presentation/         <Feature>View.swift + <Feature>ViewModel.swift, Common/, Components/
Domain/               Entities/, Repositories/ (protocols only), UseCases/
Data/                 Network/ (APIClient, Endpoint), DTOs/, DataSources/Remote/, Repositories/
Core/Utils/           AppLogger (OSLog wrapper)
```

Cross-layer rules — these are enforced by the `ios-code-reviewer` subagent:

- **Presentation** must not import or reference anything in `Data/`. ViewModels must not `import SwiftUI`. ViewModels go through UseCases — never call a Repository or DataSource directly.
- **Domain** is pure Swift: Entities are `Sendable` structs, Repositories are protocols only, UseCases conform to `UseCase` (`Input: Sendable`, `Output: Sendable`). No imports of Data or Presentation.
- **Data** depends on Domain (to implement Repository protocols) but never on Presentation. DTOs own a `toDomain()` mapper.

### Dependency injection

`AppDIContainer` (in `App/DI/`) is the composition root, instantiated in `IIP505App.swift`. It owns shared singletons (e.g. `APIClient`) and vends one `<Feature>SceneDIContainer` per feature. Each scene container builds its dependency graph privately and exposes only `makeXxxView()`. **When adding a new feature, create a new `XxxSceneDIContainer` rather than wiring dependencies inline.**

### ViewModel + View pattern

The project uses `@Observable` (not `ObservableObject`/`@Published`):

```swift
@MainActor @Observable final class XxxViewModel: BaseViewModel {
    private(set) var state: ViewState<T> = .idle   // always private(set)
    // dependencies injected via init
}

struct XxxView: View {
    @State private var viewModel: XxxViewModel     // not @StateObject

    init(viewModel: XxxViewModel) {
        _viewModel = State(initialValue: viewModel)
    }
}
```

State is modelled as `ViewState<T>` (`idle | loading | loaded(T) | error(String)`) — Views must handle all four cases. `BaseViewModel` is a `@MainActor` marker protocol; ViewModels should be `final class`.

### Networking

`APIClient` is an `actor` conforming to `APIClientProtocol`. Endpoints conform to the `Endpoint` protocol — typically built via `APIEndpoint(path:method:queryItems:...)`. Errors are normalized to `NetworkError` (`.transport`, `.invalidResponse`, `.http`, `.decoding`, `.invalidURL`). Data layer types crossing actor boundaries are marked `nonisolated struct ... : Sendable`.

### Pagination convention

When a ViewModel paginates (see `ProductViewModel`), it exposes `private(set) var isLoadingMore: Bool` and `private(set) var hasMore: Bool`, guards `loadMore()` with `hasMore && !isLoadingMore`, and on a `loadMore` error keeps the existing `.loaded` state rather than overwriting it with `.error`.

## Conventions specific to this repo

- Some inline comments and TODO notes are written in Vietnamese — preserve the original language when editing nearby code.
- `AppLogger` (`Core/Utils/AppLogger.swift`) exposes `network`, `app`, and `ui` `Logger` categories — prefer these over `print`.
- The `ios-code-reviewer` agent in `.claude/agents/` encodes the full layer-by-layer checklist; invoke it after non-trivial Swift edits to catch architectural drift.
