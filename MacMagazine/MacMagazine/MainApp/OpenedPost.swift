import Foundation
import SwiftUI

/// A post opened from outside the app. Each request has its own identity, so opening the same address
/// again shows the post from scratch.
struct OpenedPost: Identifiable, Hashable {
    let id = UUID()
    let url: URL
}

extension EnvironmentValues {
    /// Identity of the news navigation stack the view belongs to.
    @Entry var newsStackID: UUID?
}
