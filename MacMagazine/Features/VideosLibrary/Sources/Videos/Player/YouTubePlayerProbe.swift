import SwiftUI
import UIKit
import YouTubeLibrary

/// Finds the package's player as soon as it joins the window. Waiting for the screen to appear is too
/// late: the Search tab loads its player before that.
struct YouTubePlayerProbe: UIViewRepresentable {
    let look: @MainActor (UIView) -> Void

    func makeUIView(context: Context) -> ProbeView { ProbeView(look: look) }

    func updateUIView(_ uiView: ProbeView, context: Context) {}

    final class ProbeView: UIView {
        private let look: @MainActor (UIView) -> Void

        init(look: @escaping @MainActor (UIView) -> Void) {
            self.look = look
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }

            // The player may join the window right after this view, so look again for a moment.
            // Reloading it instead would stop videos from playing.
            Task { @MainActor [weak self] in
                for _ in 0..<20 {
                    guard let self else { return }
                    look(self)
                    guard (try? await Task.sleep(for: .milliseconds(50))) != nil else { return }
                }
            }
        }
    }
}

extension UIView {
    var youTubePlayers: [YouTubePlayer] {
        if let player = self as? YouTubePlayer {
            return [player]
        }
        return subviews.flatMap(\.youTubePlayers)
    }

    var nearestYouTubePlayer: YouTubePlayer? {
        youTubePlayers.first ?? superview?.nearestYouTubePlayer
    }
}
