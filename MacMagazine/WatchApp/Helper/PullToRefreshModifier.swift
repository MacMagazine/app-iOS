import SwiftUI
import WatchKit

/// `refreshable` has no effect on watchOS lists, so this reads the pull from the scroll position.
private struct PullToRefreshModifier: ViewModifier {
    @State private var distance: CGFloat = 0
    @State private var isPulling = false
    @State private var willRefresh = false

    let action: () -> Void

    private static let requiredDistance: CGFloat = 36

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                max(0, -(geometry.contentOffset.y + geometry.contentInsets.top))
            } action: { _, distance in
                self.distance = distance
                updateWillRefresh()
            }
            .onScrollPhaseChange { _, phase in
                isPulling = phase == .interacting
                guard !isPulling, willRefresh else { return }
                willRefresh = false
                action()
            }
            .overlay(alignment: .top) { indicator }
    }

    private var indicator: some View {
        let progress = min(distance / Self.requiredDistance, 1)

        return Image(systemName: "arrow.clockwise")
            .font(.title3.bold())
            .foregroundStyle(willRefresh ? .primary : .secondary)
            .rotationEffect(.degrees(progress * 360))
            .scaleEffect(willRefresh ? 1.2 : 1)
            .animation(.spring(duration: 0.2), value: willRefresh)
            .opacity(progress)
            .frame(height: distance)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func updateWillRefresh() {
        guard isPulling else { return }
        let hasPulledEnough = distance >= Self.requiredDistance
        guard hasPulledEnough != willRefresh else { return }
        willRefresh = hasPulledEnough
        if hasPulledEnough {
            WKInterfaceDevice.current().play(.click)
        }
    }
}

extension View {
    /// Refreshes when the list is pulled down past its first item and released.
    func onPullToRefresh(perform action: @escaping () -> Void) -> some View {
        modifier(PullToRefreshModifier(action: action))
    }
}
