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
                return
            }
            state.fullScreen = MacFullScreen(window: macWindow)

            guard let onConfirm = state.onConfirm else { return }
            state.nativeButton = MacDefaultButton.add(titled: "OK", to: macWindow, action: onConfirm)
            state.nativeButton?.follow(traitCollection.userInterfaceStyle)
        }
    }

    override public func viewDidLoad() {
        super.viewDidLoad()
        registerForTraitChanges([UITraitActiveAppearance.self]) { (controller: Self, _) in
            if controller.traitCollection.activeAppearance == .active {
                controller.state.onActivate?()
            }
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (controller: Self, _) in
            controller.state.nativeButton?.follow(controller.traitCollection.userInterfaceStyle)
        }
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
