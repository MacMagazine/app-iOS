import SwiftUI
import UIKit

/// Size of the texts of the app on this device: the one set in iOS, unless the user picked another just for the app.
@MainActor
@Observable
public final class TextSizePreferences {
    private enum Key {
        static let customSize = "custom_text_size"
    }

    public static let shared: TextSizePreferences = {
        let preferences = TextSizePreferences(systemSize: currentSystemSize)
        preferences.followSystem()
        return preferences
    }()

    /// macOS ignores Dynamic Type in iPad apps; `ContentZoom` does this job there.
    public static var isAvailable: Bool { !ProcessInfo.processInfo.isiOSAppOnMac }

    /// Sizes to choose from. Like in iOS, the accessibility ones only show up for who already uses them.
    /// They don't depend on later choices, so that the scale does not change while it is being dragged.
    public private(set) var availableSizes: [DynamicTypeSize]

    /// `nil` while the app follows the system.
    public private(set) var customSize: DynamicTypeSize? {
        didSet { defaults.set(customSize.map { UIContentSizeCategory($0).rawValue }, forKey: Key.customSize) }
    }

    public var size: DynamicTypeSize { customSize ?? systemSize }

    /// Leaving the size of the system starts from that same size, so nothing changes until another one is picked.
    public var usesSystemSize: Bool {
        get { customSize == nil }
        set { customSize = newValue ? nil : size }
    }

    private var systemSize: DynamicTypeSize

    @ObservationIgnored
    private let defaults: UserDefaults

    init(systemSize: DynamicTypeSize, defaults: UserDefaults = .standard) {
        let customSize = defaults.string(forKey: Key.customSize)
            .flatMap { DynamicTypeSize(UIContentSizeCategory(rawValue: $0)) }
        self.defaults = defaults
        self.systemSize = systemSize
        self.customSize = customSize
        self.availableSizes = Self.sizes(including: [systemSize, customSize])
    }

    /// Picks the size at a position of `availableSizes`.
    public func select(at index: Int) {
        guard availableSizes.indices.contains(index), availableSizes[index] != customSize else { return }
        customSize = availableSizes[index]
    }

    /// Back to how the app comes, for when the user resets the settings.
    public func restoreDefaults() {
        customSize = nil
    }

    func systemSizeDidChange(to size: DynamicTypeSize) {
        systemSize = size
        availableSizes = Self.sizes(including: [size, customSize])
    }
}

private extension TextSizePreferences {
    static var currentSystemSize: DynamicTypeSize {
        DynamicTypeSize(UIApplication.shared.preferredContentSizeCategory) ?? .large
    }

    static func sizes(including current: [DynamicTypeSize?]) -> [DynamicTypeSize] {
        let needsAccessibilitySizes = current.contains { $0?.isAccessibilitySize == true }
        return DynamicTypeSize.allCases.filter { needsAccessibilitySizes || !$0.isAccessibilitySize }
    }

    func followSystem() {
        Task { [weak self] in
            let changes = NotificationCenter.default
                .notifications(named: UIContentSizeCategory.didChangeNotification)
                .map { _ in }
            for await _ in changes {
                self?.systemSizeDidChange(to: Self.currentSystemSize)
            }
        }
    }
}
