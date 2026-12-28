import UIKit

/// Takes the safe area of the window from the video, and keeps the controls next to it, above and below.
final class MacVideoInsetsView: UIView {
    /// The system's bars, with the margins it gives them and the same space between each one and the video.
    private static let topControlsHeight: CGFloat = 59
    private static let bottomControlsHeight: CGFloat = 62

    private weak var player: UIViewController?
    private let videoSize: () -> CGSize

    init(player: UIViewController, videoSize: @escaping () -> CGSize) {
        self.player = player
        self.videoSize = videoSize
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

    override func layoutSubviews() {
        super.layoutSubviews()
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
        let barHeight = barHeight(in: window.bounds.size)
        player.additionalSafeAreaInsets.top = -top
        player.children.forEach {
            $0.additionalSafeAreaInsets.top = max(top, barHeight - Self.topControlsHeight)
            $0.additionalSafeAreaInsets.bottom = max(0, barHeight - Self.bottomControlsHeight)
        }
    }

    /// The black bars above and below the video. Without room for the controls there, they go over the video.
    func barHeight(in size: CGSize) -> CGFloat {
        let videoSize = videoSize()
        guard videoSize.width > 0, videoSize.height > 0 else { return 0 }
        let scale = min(size.width / videoSize.width, size.height / videoSize.height)
        return (size.height - videoSize.height * scale) / 2
    }
}
