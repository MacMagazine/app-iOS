import CoreGraphics

/// Vertical room the app keeps for the window buttons once the Mac title bar is hidden.
enum MacWindowInsets {
    /// Puts the navigation bar on the same line as the window buttons.
    static let sharedRow: CGFloat = 2
    /// Starts the navigation bar right below the window buttons.
    static let ownRow: CGFloat = 46

    /// The system reserves the whole title bar as safe area; this gives back the part the app does not need.
    /// Smaller values mean there is no title bar over the content (full screen, or it could not be hidden).
    static func additionalTop(systemTop: CGFloat, buttonsShareRow: Bool) -> CGFloat {
        guard systemTop > ownRow else { return 0 }
        return (buttonsShareRow ? sharedRow : ownRow) - systemTop
    }
}
