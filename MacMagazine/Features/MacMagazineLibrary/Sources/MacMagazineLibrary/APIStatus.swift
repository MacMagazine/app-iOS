import Foundation

/// Where the loading of a list stands.
public enum APIStatus: Equatable, Sendable {
    case idle
    case loading
    case done
    case error(reason: String)

    public var reason: String? {
        guard case let .error(reason) = self else { return nil }
        return reason
    }
}
