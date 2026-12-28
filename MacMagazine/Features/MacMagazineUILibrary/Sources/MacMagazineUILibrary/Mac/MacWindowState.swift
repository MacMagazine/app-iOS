import Observation
import SwiftUI

/// Tells the window whether its close, minimize and zoom buttons sit over the sidebar.
@MainActor
@Observable
public final class MacWindowState {
    public var buttonsShareRow = false {
        didSet {
            if oldValue != buttonsShareRow { onChange?() }
        }
    }

    /// Called when the window becomes the one in use, which the scene life cycle does not tell on a Mac.
    @ObservationIgnored
    public var onActivate: (() -> Void)?

    /// Closes a window that has a default button instead of the window buttons.
    @ObservationIgnored
    public var onConfirm: (() -> Void)?

    /// Called with the height that shows the whole content, button included, without scrolling.
    @ObservationIgnored
    public var onFittingHeightChange: ((CGFloat) -> Void)?

    /// Whether macOS draws the default button, so the content only has to leave room for it.
    var hasNativeButton = false

    /// Whether macOS could not draw the default button, so the content has to show its own.
    public internal(set) var needsButton = false

    @ObservationIgnored
    var nativeButton: MacDefaultButton? {
        didSet {
            hasNativeButton = nativeButton != nil
            nativeButton?.contentEnd = contentEnd
            nativeButton?.tint = defaultButtonTint
        }
    }

    @ObservationIgnored
    public var defaultButtonTint: UIColor? {
        didSet { nativeButton?.tint = defaultButtonTint }
    }

    /// Where the content ends, from the top of the window. The default button is right above it.
    @ObservationIgnored
    var contentEnd: CGFloat = 0 {
        didSet { nativeButton?.contentEnd = contentEnd }
    }

    /// The default button is drawn over the whole window, so it has to leave while a sheet is open.
    @ObservationIgnored
    public var hasSheet = false {
        didSet { nativeButton?.isHidden = hasSheet }
    }

    @ObservationIgnored
    var fullScreen: MacFullScreen?

    @ObservationIgnored
    var toolTips: MacToolTips?

    @ObservationIgnored
    var videoPlayer: MacVideoPlayer?

    /// The theme chosen in the app, if any.
    @ObservationIgnored
    var colorScheme: ColorScheme? {
        didSet { applyColorScheme() }
    }

    @ObservationIgnored
    weak var macWindow: NSObject? {
        didSet { applyColorScheme() }
    }

    @ObservationIgnored
    var showsSidebarMaterial = false

    @ObservationIgnored
    var onChange: (() -> Void)?

    public init() {}

    private func applyColorScheme() {
        guard let macWindow else { return }
        MacAppearance.apply(colorScheme, to: macWindow)
    }
}

public extension EnvironmentValues {
    @MainActor @Entry
    var macWindowState: MacWindowState?
}
