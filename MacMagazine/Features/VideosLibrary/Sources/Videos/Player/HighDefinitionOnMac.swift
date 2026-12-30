import MacMagazineLibrary
import SwiftUI

public extension View {
    /// Apply to views that contain the YouTube player, so videos on a Mac are not limited to 360p.
    @ViewBuilder
    func highDefinitionOnMac() -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            background(YouTubePlayerProbe { probe in
                probe.window?.youTubePlayers
                    .filter { $0.customUserAgent != Utils.safariUserAgent }
                    .forEach { $0.customUserAgent = Utils.safariUserAgent }
            }.accessibilityHidden(true))
        } else {
            self
        }
    }
}
