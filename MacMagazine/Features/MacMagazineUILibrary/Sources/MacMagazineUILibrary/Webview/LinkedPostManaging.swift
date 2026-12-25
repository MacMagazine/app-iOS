import Foundation
import SwiftUI

/// Keeps the favorite and read marks of posts known only by their link, which may not be stored on the
/// device yet.
@MainActor
public protocol LinkedPostManaging: AnyObject {
    /// Title of the post, or `nil` when it is not stored on the device.
    func title(for url: URL) -> String?

    /// Whether the post is a favorite, or `nil` when the URL is not a post and can't be favorited.
    func isFavorite(_ url: URL) -> Bool?

    func toggleFavorite(_ url: URL) async throws

    /// Marks the post as read, returning `false` when it isn't stored on the device.
    @discardableResult
    func markAsRead(_ url: URL) -> Bool
}

public extension EnvironmentValues {
    @MainActor @Entry
    var linkedPosts: (any LinkedPostManaging)?
}
