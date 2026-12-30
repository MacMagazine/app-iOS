import SwiftUI
import WatchKit

/// Times the press itself: in a list, watchOS calls the action of `onLongPressGesture` half a second late.
private struct PressAndHoldModifier: ViewModifier {
    @State private var isPressing = false

    let onTouch: () -> Void
    let action: () -> Void

    private static let duration: TimeInterval = 0.35
    private static let shrinkDuration: TimeInterval = 0.2

    /// Keeps the content still during taps and scrolling, which also start with a touch.
    private static let shrinkDelay: TimeInterval = 0.05

    func body(content: Content) -> some View {
        content
            .clipShape(.rect(cornerRadius: isPressing ? 40 : 0))
            .scaleEffect(isPressing ? 0.9 : 1)
            .animation(
                isPressing ? .easeOut(duration: Self.shrinkDuration).delay(Self.shrinkDelay) : .spring(duration: 0.3),
                value: isPressing
            )
            .onLongPressGesture(minimumDuration: .infinity) {
            } onPressingChanged: { isPressing in
                self.isPressing = isPressing
                onTouch()
            }
            .task(id: isPressing) {
                guard isPressing else { return }
                try? await Task.sleep(for: .seconds(Self.duration))
                guard !Task.isCancelled else { return }
                WKInterfaceDevice.current().play(.start)
                action()
            }
    }
}

extension View {
    /// Shrinks the view while it's pressed, and gives haptic feedback when the action happens.
    ///
    /// - Parameter onTouch: Called for any touch, including the ones that start a tap or a scroll.
    func onPressAndHold(perform action: @escaping () -> Void, onTouch: @escaping () -> Void) -> some View {
        modifier(PressAndHoldModifier(onTouch: onTouch, action: action))
    }
}
