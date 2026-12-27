import SwiftUI
import WatchKit

/// `refreshable` has no effect on watchOS lists, so this reads the pull from the scroll position.
///
/// A finger refreshes when it's lifted after pulling far enough. The Digital Crown stretches the list
/// almost as much with a slight turn as with a strong one, so what counts is to keep turning it.
private struct PullToRefreshModifier: ViewModifier {
    private enum Source {
        case finger
        case crown
    }

    @State private var distance: CGFloat = 0
    @State private var crownProgress: CGFloat = 0
    @State private var isPulling = false
    @State private var willRefresh = false
    @State private var source = Source.finger

    let lastTouch: () -> Date
    let action: () -> Void

    private static let fingerDistance: CGFloat = 36
    private static let crownDuration: TimeInterval = 0.6
    private static let touchLifetime: TimeInterval = 0.5
    private static let indicatorHeight: CGFloat = 44
    private static let indicatorFadeDistance: CGFloat = 8

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                max(0, -(geometry.contentOffset.y + geometry.contentInsets.top))
            } action: { _, distance in
                self.distance = distance
                updateFingerPull()
            }
            .onScrollPhaseChange { oldPhase, phase in
                isPulling = phase == .interacting
                if isPulling, oldPhase != .interacting { updateSource() }
                finishPull(phase: phase)
            }
            .task(id: isTurningCrownAtTop) {
                guard isTurningCrownAtTop else { return }
                await trackCrownPull()
            }
            .overlay(alignment: .top) { indicator }
    }

    private var isTurningCrownAtTop: Bool {
        source == .crown && isPulling && distance > 0
    }

    private var indicator: some View {
        let fingerProgress = min(distance / Self.fingerDistance, 1)
        let progress = source == .finger ? fingerProgress : crownProgress

        return Image(systemName: "arrow.clockwise")
            .font(.title3.bold())
            .foregroundStyle(willRefresh ? .primary : .secondary)
            .shadow(radius: 4)
            .rotationEffect(.degrees(progress * 360))
            .scaleEffect(willRefresh ? 1.2 : 1)
            .animation(.spring(duration: 0.2), value: willRefresh)
            .opacity(source == .finger ? fingerProgress : min(distance / Self.indicatorFadeDistance, 1))
            .frame(height: max(distance, Self.indicatorHeight))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func updateSource() {
        let newSource: Source = Date.now.timeIntervalSince(lastTouch()) < Self.touchLifetime ? .finger : .crown
        guard newSource != source else { return }
        source = newSource
        willRefresh = false
        crownProgress = 0
    }

    private func updateFingerPull() {
        guard source == .finger, isPulling else { return }
        let hasPulledEnough = distance >= Self.fingerDistance
        guard hasPulledEnough != willRefresh else { return }
        willRefresh = hasPulledEnough
        if hasPulledEnough { playHaptic() }
    }

    /// Adds up the turns made before the list comes to rest, as the Digital Crown takes more than one.
    private func trackCrownPull() async {
        let previousProgress = crownProgress
        let start = Date.now

        while !willRefresh {
            try? await Task.sleep(for: .milliseconds(30))
            guard !Task.isCancelled else { return }
            crownProgress = min(previousProgress + Date.now.timeIntervalSince(start) / Self.crownDuration, 1)

            if crownProgress == 1 {
                willRefresh = true
                playHaptic()
                action()
            }
        }
    }

    private func finishPull(phase: ScrollPhase) {
        if source == .finger, willRefresh, !isPulling {
            willRefresh = false
            action()
        }
        if phase == .idle {
            willRefresh = false
            crownProgress = 0
        }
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
