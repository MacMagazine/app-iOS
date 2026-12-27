import Observation
import SwiftUI
import UIKit

/// Zoom level the user picked for the content in the View menu.
@MainActor
@Observable
public final class ContentZoom {
    public static let shared = ContentZoom()

    static let levels: [CGFloat] = [0.75, 0.85, 1, 1.15, 1.3, 1.5]
    private static let actualSize: CGFloat = 1
    private static let storageKey = "contentZoomLevel"

    /// The iPhone has no menu bar to change it. A Mac identifies itself as an iPad.
    static var isAvailable: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    public private(set) var level: CGFloat {
        didSet { defaults.set(Double(level), forKey: Self.storageKey) }
    }

    public var canIncrease: Bool { next != nil }
    public var canDecrease: Bool { previous != nil }
    public var isActualSize: Bool { level == Self.actualSize }

    @ObservationIgnored
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = CGFloat(defaults.double(forKey: Self.storageKey))
        level = Self.levels.contains(stored) ? stored : Self.actualSize
    }

    public func increase() {
        if let next { level = next }
    }

    public func decrease() {
        if let previous { level = previous }
    }

    public func reset() {
        level = Self.actualSize
    }
}

private extension ContentZoom {
    var next: CGFloat? { Self.levels.first { $0 > level } }
    var previous: CGFloat? { Self.levels.last { $0 < level } }
}
