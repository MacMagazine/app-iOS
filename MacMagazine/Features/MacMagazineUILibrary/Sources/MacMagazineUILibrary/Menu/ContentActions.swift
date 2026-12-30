import Foundation
import Observation

/// What the content on screen offers to the menu bar of the Mac and the iPad.
@MainActor
@Observable
public final class ContentActions {
    public internal(set) var refresh = ContentSlot<@MainActor () async -> Void>()
    public internal(set) var favoritesFilter = ContentSlot<ContentToggle>()
    public internal(set) var favoritePost = ContentSlot<ContentToggle>()
    public internal(set) var page = ContentSlot<ContentPage>()

    public init() {}
}

public struct ContentToggle {
    public let isOn: Bool
    public let toggle: @MainActor () -> Void
}

public struct ContentPage {
    public let url: URL
    public let title: String
    public let goBack: (@MainActor () -> Void)?
}

/// Keeps what each visible view registered. The latest one wins, and the previous one is back when it leaves,
/// because SwiftUI may show a view before removing the one it replaces.
public struct ContentSlot<Value> {
    private var entries: [(id: UUID, value: Value)] = []

    public var current: Value? { entries.last?.value }

    mutating func set(_ value: Value?, for id: UUID) {
        guard let value else {
            entries.removeAll { $0.id == id }
            return
        }
        if let index = entries.firstIndex(where: { $0.id == id }) {
            entries[index].value = value
        } else {
            entries.append((id, value))
        }
    }
}
