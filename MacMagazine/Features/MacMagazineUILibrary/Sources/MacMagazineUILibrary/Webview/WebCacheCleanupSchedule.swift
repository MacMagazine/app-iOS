import Foundation

/// Decides when the web cache is due for a periodic cleanup.
///
/// The first run only records the date, so a fresh install never starts by wiping anything.
public struct WebCacheCleanupSchedule {
    static let lastCleanupKey = "lastWebCacheCleanup"
    static let interval: TimeInterval = 7 * 24 * 60 * 60

    let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    @MainActor
    public func runIfNeeded(now: Date = Date(), clear: @MainActor () async -> Void) async {
        guard let last = defaults.object(forKey: Self.lastCleanupKey) as? Date else {
            defaults.set(now, forKey: Self.lastCleanupKey)
            return
        }
        guard now.timeIntervalSince(last) >= Self.interval else { return }
        await clear()
        defaults.set(now, forKey: Self.lastCleanupKey)
    }
}
