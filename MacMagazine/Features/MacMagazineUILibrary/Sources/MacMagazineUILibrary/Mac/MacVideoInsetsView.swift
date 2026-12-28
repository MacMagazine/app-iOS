import UIKit

/// Follows the safe area of the window, taking it from the video and giving it back to the controls.
final class MacVideoInsetsView: UIView {
    private weak var player: UIViewController?

    init(player: UIViewController) {
        self.player = player
        super.init(frame: .zero)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard let window else { return }
        frame = window.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        updateInsets()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        updateInsets()
    }
}

private extension MacVideoInsetsView {
    func updateInsets() {
        guard let window, let player else { return }
        let top = window.safeAreaInsets.top
        player.additionalSafeAreaInsets.top = -top
        player.children.forEach { $0.additionalSafeAreaInsets.top = top }
    }
}
