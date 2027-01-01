import SwiftUI
import UIKit

public extension UIWindow {
    /// Keeps everything in the window, sheets and alerts included, in the text size picked for the app.
    func followTextSize(of preferences: TextSizePreferences = .shared) {
        guard TextSizePreferences.isAvailable else { return }

        withObservationTracking {
            apply(preferences.customSize)
        } onChange: { [weak self] in
            Task { @MainActor in self?.followTextSize(of: preferences) }
        }
    }

    private func apply(_ size: DynamicTypeSize?) {
        if let size {
            traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(size)
        } else if traitOverrides.contains(UITraitPreferredContentSizeCategory.self) {
            traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
        }
    }
}
