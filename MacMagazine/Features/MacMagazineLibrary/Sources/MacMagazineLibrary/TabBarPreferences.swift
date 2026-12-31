import Foundation

/// How the user wants the tab bar to look on this device.
@MainActor
@Observable
public final class TabBarPreferences {
    private enum Key {
        static let showsOnlyIcons = "tab_bar_only_icons"
    }

    public var showsOnlyIcons: Bool {
        didSet { defaults.set(showsOnlyIcons, forKey: Key.showsOnlyIcons) }
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.showsOnlyIcons = defaults.bool(forKey: Key.showsOnlyIcons)
    }

    /// Back to how the app comes, for when the user resets the settings.
    public func restoreDefaults() {
        showsOnlyIcons = false
    }
}
