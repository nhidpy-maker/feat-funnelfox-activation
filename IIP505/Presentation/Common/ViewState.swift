import Foundation

public enum ViewState<Value> {
    case idle
    case loading
    case loaded(Value)
    case error(String)
}

public extension ViewState {
    var value: Value? {
        if case .loaded(let v) = self { return v }
        return nil
    }

    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }
}
