import MacMagazineUILibrary
import SwiftUI
import UIKit
import WebKit
import YouTubeLibrary

@MainActor
enum OptionalCaptions {
    /// Only affects pages loaded after this call. Returns `true` when the script was added.
    @discardableResult
    static func install(on controller: WKUserContentController) -> Bool {
        let script = MMWebViewUserScripts.optionalYouTubeCaptions
        guard !controller.userScripts.contains(where: { $0.source == script.source }) else { return false }

        controller.addUserScript(script)
        return true
    }
}

// MARK: - View -

/// Finds the package's player as soon as it joins the window. Waiting for the screen to appear is too
/// late: the Search tab loads its player before that.
private struct OptionalCaptionsView: UIViewRepresentable {
    func makeUIView(context: Context) -> ProbeView { ProbeView() }

    func updateUIView(_ uiView: ProbeView, context: Context) {}

    final class ProbeView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window else { return }

            // The player may join the window right after this view, so look again for a moment.
            // Reloading it instead would stop videos from playing.
            Task { @MainActor [weak window] in
                for _ in 0..<20 {
                    window?.youTubePlayers.forEach { player in
                        OptionalCaptions.install(on: player.configuration.userContentController)
                    }
                    guard (try? await Task.sleep(for: .milliseconds(50))) != nil else { return }
                }
            }
        }
    }
}

private extension UIView {
    var youTubePlayers: [YouTubePlayer] {
        if let player = self as? YouTubePlayer {
            return [player]
        }
        return subviews.flatMap(\.youTubePlayers)
    }
}

public extension View {
    /// Apply to views that contain the YouTube player, so captions can be turned on and off.
    func optionalCaptions() -> some View {
        background(OptionalCaptionsView().accessibilityHidden(true))
    }
}
