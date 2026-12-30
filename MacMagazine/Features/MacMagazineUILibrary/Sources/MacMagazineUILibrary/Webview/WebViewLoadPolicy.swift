import Foundation
import SwiftUI

/// Pure decision logic for the WebView lifecycle, extracted for testability.
enum WebViewLoadPolicy {
    /// A load is needed only when the current trigger has not already completed.
    /// When a covered view's `.task(id:)` restarts on pop-back, the trigger is
    /// unchanged and the redundant reload must be skipped to preserve the
    /// reading position.
    static func shouldLoad(trigger: UUID, completedTrigger: UUID?) -> Bool {
        trigger != completedTrigger
    }

    /// Waits before each automatic retry of a load that failed for lack of connectivity.
    /// The network often takes a moment to come back, and to be seen by the app, after
    /// leaving airplane mode or resuming from the background, so a single immediate
    /// attempt is not enough.
    static let autoRetryDelays: [Duration] = [.seconds(1), .seconds(3), .seconds(8)]

    /// How long to wait before the next automatic retry, or `nil` when none should happen.
    /// Only connectivity failures are retried, and only while the app is active.
    static func autoRetryDelay(status: WebViewStatus, isAppActive: Bool, attempt: Int) -> Duration? {
        guard isAppActive,
              case .error(.connection) = status,
              autoRetryDelays.indices.contains(attempt) else { return nil }
        return autoRetryDelays[attempt]
    }

    /// Color-scheme changes reported while the scene is not active are the
    /// system rendering app-switcher snapshots in both appearances — not a real
    /// appearance change — and must not trigger a reload.
    static func shouldHandleColorSchemeChange(scenePhase: ScenePhase) -> Bool {
        scenePhase == .active
    }

    /// On return to the active scene, reload only if the appearance genuinely
    /// changed while the scene was away.
    static func needsColorSchemeReconciliation(current: ColorScheme, applied: ColorScheme?) -> Bool {
        guard let applied else { return false }
        return current != applied
    }
}
