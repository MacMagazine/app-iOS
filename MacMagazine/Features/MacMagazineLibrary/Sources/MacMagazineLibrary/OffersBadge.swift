import Foundation

/// Counts the offer posts that arrived since the user last opened the offers tab.
@MainActor
@Observable
public final class OffersBadge {
    private enum Key {
        static let isEnabled = "offers_badge_enabled"
        static let lastSeen = "offers_badge_last_seen"
    }

    public var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Key.isEnabled) }
    }

    /// Number to show on the tab; zero hides the badge.
    public var newPosts: Int { isEnabled ? unseen : 0 }

    private var unseen = 0
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isEnabled = defaults.object(forKey: Key.isEnabled) as? Bool ?? true
    }

    /// Compares against the newest offer the user had on screen, not the time of the visit: an offer
    /// published before the visit but downloaded only after it still counts as new.
    public func update(offerDates: [Date], isShowingOffers: Bool) {
        guard let newest = offerDates.max() else {
            unseen = 0
            return
        }
        guard !isShowingOffers,
              let lastSeen = defaults.object(forKey: Key.lastSeen) as? Date else {
            markAsSeen(newest)
            return
        }
        unseen = offerDates.count { $0 > lastSeen }
    }

    /// Back to how the app comes, for when the user resets the settings.
    public func restoreDefaults() {
        isEnabled = true
    }
}

private extension OffersBadge {
    func markAsSeen(_ date: Date) {
        let lastSeen = defaults.object(forKey: Key.lastSeen) as? Date ?? .distantPast
        defaults.set(max(date, lastSeen), forKey: Key.lastSeen)
        unseen = 0
    }
}
