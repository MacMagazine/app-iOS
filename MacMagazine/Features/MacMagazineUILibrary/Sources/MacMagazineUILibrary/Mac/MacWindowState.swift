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

    /// Called with the height that shows the whole content on screen, button included, without scrolling, and
    /// whether that content is the one the window opens with.
    @ObservationIgnored
    public var onFittingHeightChange: ((CGFloat, Bool) -> Void)?

    /// The screen in front, the only one that places the default button and sets the height of the window.
    @ObservationIgnored
    var frontContent: UUID?

    @ObservationIgnored
    private var resizing: Task<Void, Never>?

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

    /// Moves the bottom of the window until it has this height, in the points of the app.
    /// - Returns: Whether the window can be animated. `completion` is only called when it can, at the end.
    public func animateHeight(
        to height: CGFloat,
        in window: UIWindow,
        completion: @escaping @MainActor () -> Void
    ) -> Bool {
        resizing?.cancel()
        guard !UIAccessibility.isReduceMotionEnabled,
              let macWindow,
              window.bounds.width > 0,
              macWindow.value(forKey: "visible") as? Bool == true,
              let frame = (macWindow.value(forKey: "frame") as? NSValue)?.cgRectValue else {
            return false
        }

        let scale = frame.width / window.bounds.width
        resizing = Task {
            guard await MacWindowHeight.animate(macWindow, to: (height * scale).rounded(.down)) else { return }
            completion()
        }
        return true
    }

    private func applyColorScheme() {
        guard let macWindow else { return }
        MacAppearance.apply(colorScheme, to: macWindow)
    }
}

public extension EnvironmentValues {
    @MainActor @Entry
    var macWindowState: MacWindowState?
}
