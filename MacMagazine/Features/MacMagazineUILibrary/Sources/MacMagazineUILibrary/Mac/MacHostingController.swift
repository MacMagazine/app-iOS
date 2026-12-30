import SwiftUI
import UIKit

/// Hosts a SwiftUI hierarchy in a Mac window without title bar, keeping the content clear of the window buttons.
public final class MacHostingController<Content: View>: UIHostingController<Content> {
    private let state: MacWindowState

    public init(rootView: Content, state: MacWindowState) {
        self.state = state
        super.init(rootView: rootView)
        state.onChange = { [weak self] in
            self?.updateTopInset(animated: true)
            self?.view.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    @MainActor
    dynamic required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func hideTitleBar(options: MacWindowOptions) {
        guard let window = view.window else { return }
        if !options.showsButtons { state.buttonsShareRow = true }
        let opening = MacOpeningWindow(options: options)
        Task {
            guard let macWindow = await MacTitleBar.hide(in: window, opening: opening, options: options) else {
                state.needsButton = state.onConfirm != nil
                return
            }
            state.fullScreen = MacFullScreen(window: macWindow)
            state.toolTips = MacToolTips(window: window, macWindow: macWindow)
            state.videoPlayer = MacVideoPlayer(windowScene: window.windowScene)
            state.macWindow = macWindow
            if options.hasSidebar {
                state.showsSidebarMaterial = MacSidebarMaterial.show(in: macWindow)
                view.setNeedsLayout()
            }

            guard let onConfirm = state.onConfirm else { return }
            state.nativeButton = MacDefaultButton.add(
                titled: "OK",
                to: window,
                macWindow: macWindow,
                action: onConfirm
            )
            state.needsButton = state.nativeButton == nil
        }
    }

    override public func viewDidLoad() {
        super.viewDidLoad()
        registerForTraitChanges([UITraitActiveAppearance.self]) { (controller: Self, _) in
            if controller.traitCollection.activeAppearance == .active {
                controller.state.onActivate?()
            }
        }
    }

    /// The split view comes and goes with the layout, always opaque at first.
    override public func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if state.showsSidebarMaterial { MacSidebarMaterial.uncover(in: self) }
    }

    override public func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateTopInset(animated: false)
    }
}

private extension MacHostingController {
    func updateTopInset(animated: Bool) {
        let inset = MacWindowInsets.additionalTop(
            systemTop: view.safeAreaInsets.top - additionalSafeAreaInsets.top,
            buttonsShareRow: state.buttonsShareRow
        )
        guard abs(inset - additionalSafeAreaInsets.top) > 0.5 else { return }

        guard animated else {
            additionalSafeAreaInsets.top = inset
            return
        }
        UIView.animate(withDuration: 0.25) {
            self.additionalSafeAreaInsets.top = inset
            self.view.layoutIfNeeded()
        }
    }
}
