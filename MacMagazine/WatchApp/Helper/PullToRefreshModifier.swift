import SwiftUI
import WatchKit

/// `refreshable` has no effect on watchOS lists, so this reads the pull from the scroll position.
///
/// A finger pulls further and refreshes when it's lifted. The Digital Crown stretches the list much
/// less, has nothing to lift and the list springs back by itself, so it refreshes right away.
private struct PullToRefreshModifier: ViewModifier {
    private enum Source {
        case finger
        case crown

        var requiredDistance: CGFloat {
            switch self {
            case .finger: 36
            case .crown: 14
            }
        }
    }

    @State private var distance: CGFloat = 0
    @State private var isPulling = false
    @State private var willRefresh = false
    @State private var source = Source.finger
    @State private var topReachedAt: Date?

    let lastTouch: () -> Date
    let action: () -> Void

    /// Longer than the bounce of a list that gets to the top at full speed.
    private static let bounceDuration: TimeInterval = 0.6
    private static let touchLifetime: TimeInterval = 0.5
    private static let indicatorHeight: CGFloat = 44

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                -(geometry.contentOffset.y + geometry.contentInsets.top)
            } action: { _, offset in
                topReachedAt = offset < -1 ? nil : topReachedAt ?? .now
                distance = max(0, offset)
                updateWillRefresh()
            }
            .onScrollPhaseChange { oldPhase, phase in
                isPulling = phase == .interacting
                if isPulling, oldPhase != .interacting { updateSource() }
                finishPull(phase: phase)
            }
            .overlay(alignment: .top) { indicator }
    }

    private var indicator: some View {
        let progress = min(distance / source.requiredDistance, 1)

        return Image(systemName: "arrow.clockwise")
            .font(.title3.bold())
            .foregroundStyle(willRefresh ? .primary : .secondary)
            .shadow(radius: 4)
            .rotationEffect(.degrees(progress * 360))
            .scaleEffect(willRefresh ? 1.2 : 1)
            .animation(.spring(duration: 0.2), value: willRefresh)
            .opacity(progress)
            .frame(height: max(distance, Self.indicatorHeight))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func updateSource() {
        let newSource: Source = Date.now.timeIntervalSince(lastTouch()) < Self.touchLifetime ? .finger : .crown
        guard newSource != source else { return }
        source = newSource
        willRefresh = false
    }

    private func updateWillRefresh() {
        guard isPulling else { return }
        let hasPulledEnough = distance >= source.requiredDistance

        switch source {
        case .finger:
            guard hasPulledEnough != willRefresh else { return }
            willRefresh = hasPulledEnough
            if hasPulledEnough { playHaptic() }

        case .crown:
            guard hasPulledEnough, !willRefresh, !isBouncing else { return }
            willRefresh = true
            playHaptic()
            action()
        }
    }

    private func finishPull(phase: ScrollPhase) {
        guard willRefresh else { return }
        switch source {
        case .finger where !isPulling:
            willRefresh = false
            action()
        case .crown where phase == .idle:
            willRefresh = false
        default:
            break
        }
    }

    private var isBouncing: Bool {
        guard let topReachedAt else { return true }
        return Date.now.timeIntervalSince(topReachedAt) < Self.bounceDuration
    }

    private func playHaptic() {
        WKInterfaceDevice.current().play(.click)
    }
}

extension View {
    /// Refreshes when the list is pulled down past its first item, with a finger or the Digital Crown.
    ///
    /// - Parameter lastTouch: When the list was last touched, which tells a finger from the Digital Crown.
    ///   A drag gesture added here to find it out would keep the list from scrolling.
    func onPullToRefresh(lastTouch: @escaping () -> Date, perform action: @escaping () -> Void) -> some View {
        modifier(PullToRefreshModifier(lastTouch: lastTouch, action: action))
    }
}
