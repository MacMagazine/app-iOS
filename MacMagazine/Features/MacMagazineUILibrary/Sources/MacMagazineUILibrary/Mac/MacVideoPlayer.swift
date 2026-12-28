import AVKit
import UIKit

/// Centers the videos that fill the window on a Mac.
///
/// The system player leaves out of the video the row of the window buttons, which even grows while the controls are
/// visible. The video would sit too low and jump each time they come and go. The controls below it would stay at the
/// bottom of the window, away from the video.
@MainActor
final class MacVideoPlayer {
    private static let retryInterval = Duration.milliseconds(10)
    private static let maximumAttempts = 200

    private weak var windowScene: UIWindowScene?
    private var observation: Task<Void, Never>?

    init(windowScene: UIWindowScene?) {
        self.windowScene = windowScene
        observation = Task { [weak self] in
            for await notification in NotificationCenter.default.notifications(named: UIWindow.didBecomeVisibleNotification) {
                guard let window = notification.object as? UIWindow else { continue }
                await self?.centerVideo(in: window)
            }
        }
    }

    deinit {
        observation?.cancel()
    }

    static func player(in controller: UIViewController?) -> AVPlayerViewController? {
        guard let controller else { return nil }
        if let player = controller as? AVPlayerViewController { return player }
        return controller.children.lazy.compactMap { player(in: $0) }.first
    }
}

private extension MacVideoPlayer {
    /// The window shows up with the player still in its place on the page, which then opens the full window one.
    func centerVideo(in window: UIWindow) async {
        guard window.windowScene == windowScene, let player = Self.player(in: window.rootViewController) else { return }
        for _ in 0..<Self.maximumAttempts {
            if let fullWindowPlayer = player.presentedViewController {
                let insetsView = MacVideoInsetsView(player: fullWindowPlayer) { [weak player] in
                    player?.videoBounds.size ?? .zero
                }
                window.insertSubview(insetsView, at: 0)
                return
            }
            guard (try? await Task.sleep(for: Self.retryInterval)) != nil else { return }
        }
    }
}
