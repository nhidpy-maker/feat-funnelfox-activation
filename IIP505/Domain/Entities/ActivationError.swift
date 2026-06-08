public enum ActivationError: LocalizedError, Sendable {
    case emailNotFound
    case alreadyActivated
    case network

    public var errorDescription: String? {
        switch self {
        case .emailNotFound:
            return "We could not find the email address"
        case .alreadyActivated:
            return "This email has already been activated on another device"
        case .network:
            return "Connection error. Please try again."
        }
    }
}
