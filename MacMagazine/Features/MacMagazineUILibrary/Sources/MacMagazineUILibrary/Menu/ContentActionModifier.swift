import SwiftUI

public extension EnvironmentValues {
    @Entry var contentActions: ContentActions?
}

public extension View {
    /// Pull to refresh that is also available in the menu bar.
    func contentRefreshable(action: @escaping @MainActor () async -> Void) -> some View {
        refreshable { await action() }
            .refreshCommand(action: action)
    }

    func refreshCommand(action: @escaping @MainActor () async -> Void) -> some View {
        modifier(ContentActionModifier(slot: \.refresh, value: action, trigger: true))
    }

    func favoritesFilterCommand(isOn: Bool, isAvailable: Bool = true, toggle: @escaping @MainActor () -> Void) -> some View {
        modifier(ContentActionModifier(
            slot: \.favoritesFilter,
            value: isAvailable ? ContentToggle(isOn: isOn, toggle: toggle) : nil,
            trigger: [isOn, isAvailable]
        ))
    }

    func favoritePostCommand(isOn: Bool, isAvailable: Bool = true, toggle: @escaping @MainActor () -> Void) -> some View {
        modifier(ContentActionModifier(
            slot: \.favoritePost,
            value: isAvailable ? ContentToggle(isOn: isOn, toggle: toggle) : nil,
            trigger: [isOn, isAvailable]
        ))
    }

    func pageCommands(url: String?, title: String, goBack: (@MainActor () -> Void)?) -> some View {
        modifier(ContentActionModifier(
            slot: \.page,
            value: url.flatMap(URL.init(string:)).map { ContentPage(url: $0, title: title, goBack: goBack) },
            trigger: [url, title, goBack == nil ? nil : "goBack"]
        ))
    }
}

private struct ContentActionModifier<Value, Trigger: Equatable>: ViewModifier {
    @Environment(\.contentActions) private var actions
    @State private var id = UUID()
    @State private var isVisible = false

    let slot: ReferenceWritableKeyPath<ContentActions, ContentSlot<Value>>
    let value: Value?
    let trigger: Trigger

    func body(content: Content) -> some View {
        content
            .onAppear {
                isVisible = true
                actions?[keyPath: slot].set(value, for: id)
            }
            .onDisappear {
                isVisible = false
                actions?[keyPath: slot].set(nil, for: id)
            }
            .onChange(of: trigger) {
                guard isVisible else { return }
                actions?[keyPath: slot].set(value, for: id)
            }
    }
}
