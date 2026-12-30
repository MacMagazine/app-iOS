import Foundation

/// Pure decision logic for recovering a thumbnail whose download failed, extracted for testability.
/// A download started while the app is in the background is frozen by the system and can time out
/// on resume; without a reload the placeholder would stay on screen until the view is recreated.
public struct ImageLoadRecovery: Equatable, Sendable {
    public private(set) var hasFailed = false
    public private(set) var reloadToken = 0

    public init() {}

    public mutating func recordFailure() {
        hasFailed = true
    }

    public mutating func recordSuccess() {
        hasFailed = false
    }

    /// Bumps `reloadToken` once per failure so the image view is rebuilt and downloads again.
    public mutating func appDidBecomeActive() {
        guard hasFailed else { return }
        hasFailed = false
        reloadToken += 1
    }
}
