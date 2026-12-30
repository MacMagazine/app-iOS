import Foundation

/// Keeps macOS from reopening the windows of the last run over the ones the app places by itself.
@MainActor
public enum MacWindowRestoration {
    /// Has to be called before the app launches: by the time there is a window to leave out of the restoration,
    /// the one that a previous version of the app left behind is already on its way.
    public static func turnOff() {
        guard ProcessInfo.processInfo.isiOSAppOnMac else { return }
        UserDefaults.standard.register(defaults: ["ApplePersistenceIgnoreState": true])
    }
}
