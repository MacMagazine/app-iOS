import AVKit
@testable import MacMagazineUILibrary
import Testing
import UIKit

@Suite("Mac video player Tests")
@MainActor
struct MacVideoPlayerTests {
    private final class TitledWindow: UIWindow {
        var top: CGFloat = 0
        override var safeAreaInsets: UIEdgeInsets { UIEdgeInsets(top: top, left: 0, bottom: 0, right: 0) }
    }

    private let window = TitledWindow(frame: CGRect(x: 0, y: 0, width: 2_000, height: 1_400))
    private let player = UIViewController()
    private let controls = UIViewController()

    init() {
        player.addChild(controls)
    }

    @Test("The row of the window buttons should be taken from the video but not from the controls", arguments: [
        CGFloat(0), 85
    ])
    func insets(top: CGFloat) {
        window.top = top
        window.addSubview(MacVideoInsetsView(player: player))

        #expect(player.additionalSafeAreaInsets.top == -top)
        #expect(controls.additionalSafeAreaInsets.top == top)
    }

    @Test("The video should stay in place when the controls make the row taller")
    func insetsFollowControls() {
        window.top = 85
        let view = MacVideoInsetsView(player: player)
        window.addSubview(view)

        window.top = 105
        view.safeAreaInsetsDidChange()

        #expect(player.additionalSafeAreaInsets.top == -105)
        #expect(controls.additionalSafeAreaInsets.top == 105)
    }

    @Test("The player should be found inside the controllers of its window")
    func findsPlayer() {
        let root = UIViewController()
        let container = UIViewController()
        let videoPlayer = AVPlayerViewController()
        root.addChild(UIViewController())
        root.addChild(container)
        container.addChild(videoPlayer)

        #expect(MacVideoPlayer.player(in: root) === videoPlayer)
    }

    @Test("Windows without a player should be left alone")
    func ignoresOtherWindows() {
        let root = UIViewController()
        root.addChild(UIViewController())

        #expect(MacVideoPlayer.player(in: root) == nil)
        #expect(MacVideoPlayer.player(in: nil) == nil)
    }
}
