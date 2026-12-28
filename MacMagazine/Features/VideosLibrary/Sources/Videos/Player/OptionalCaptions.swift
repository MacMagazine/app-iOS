import MacMagazineUILibrary
import SwiftUI
import WebKit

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

public extension View {
    /// Apply to views that contain the YouTube player, so captions can be turned on and off, resumed
    /// videos do not freeze and the resolution suits the connection.
    func optionalCaptions() -> some View {
        background(YouTubePlayerProbe { probe in
            probe.window?.youTubePlayers.forEach { player in
                let controller = player.configuration.userContentController
                guard OptionalCaptions.install(on: controller) else { return }
                controller.addUserScript(MMWebViewUserScripts.unfreezeYouTube)
                VideoResolutionMessageHandler.shared.install(on: controller)
                #if targetEnvironment(simulator)
                controller.addUserScript(MMWebViewUserScripts.hideUnplayableCodecs)
                #endif
            }
        }.accessibilityHidden(true))
    }
}
