import SwiftUI
import WatchKit

private struct PressAndHoldModifier: ViewModifier {
    @State private var isPressing = false

    let action: () -> Void

    private static let duration: TimeInterval = 0.4

    /// Keeps the content still during taps and scrolling, which also start with a touch.
    private static let shrinkDelay: TimeInterval = 0.1

    func body(content: Content) -> some View {
        content
            .clipShape(.rect(cornerRadius: isPressing ? 40 : 0))
            .scaleEffect(isPressing ? 0.9 : 1)
            .animation(
                isPressing ? .easeOut(duration: Self.duration - Self.shrinkDelay).delay(Self.shrinkDelay) : .spring(duration: 0.3),
                value: isPressing
            )
            .onLongPressGesture(minimumDuration: Self.duration) {
                WKInterfaceDevice.current().play(.click)
                action()
            } onPressingChanged: { isPressing in
                self.isPressing = isPressing
            }
    }
}

extension View {
    /// Shrinks the view while it's pressed, and gives haptic feedback when the action happens.
    func onPressAndHold(perform action: @escaping () -> Void) -> some View {
        modifier(PressAndHoldModifier(action: action))
    }
}
