import Foundation
import SwiftUI

/// Favorites posts opened from a link inside another post, which may not be stored on the device yet.
@MainActor
public protocol LinkedPostFavoriting: AnyObject {
    /// Title of the post, or `nil` when it is not stored on the device.
    func title(for url: URL) -> String?

    /// Whether the post is a favorite, or `nil` when the URL is not a post and can't be favorited.
    func isFavorite(_ url: URL) -> Bool?

    func toggleFavorite(_ url: URL) async throws
}

public extension EnvironmentValues {
    @MainActor @Entry
    var linkedPostFavorites: (any LinkedPostFavoriting)?
}
