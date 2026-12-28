import SwiftUI

/// The app can have its own theme, which UIKit only tells to the Mac window when it opens.
@MainActor
enum MacAppearance {
    static func apply(_ colorScheme: ColorScheme?, to macWindow: NSObject) {
        let selector = NSSelectorFromString("appearanceNamed:")
        guard macWindow.responds(to: NSSelectorFromString("setAppearance:")),
              let appearanceClass = NSClassFromString("NSAppearance") as? NSObject.Type,
              appearanceClass.responds(to: selector) else {
            return
        }
        let appearance = name(for: colorScheme).flatMap {
            appearanceClass.perform(selector, with: $0)?.takeUnretainedValue()
        }
        macWindow.setValue(appearance, forKey: "appearance")
    }

    /// - Returns: Nothing to follow the system: UIKit takes the theme of the window for the one of the system.
    static func name(for colorScheme: ColorScheme?) -> String? {
        switch colorScheme {
        case .light: "NSAppearanceNameAqua"
        case .dark: "NSAppearanceNameDarkAqua"
        default: nil
        }
    }
}
