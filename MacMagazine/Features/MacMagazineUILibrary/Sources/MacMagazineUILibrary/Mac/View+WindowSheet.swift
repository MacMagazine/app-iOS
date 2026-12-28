import SwiftUI

public extension View {
    /// A sheet that covers the whole window on a Mac, where the small windows that use it would otherwise
    /// show a strip of the content behind it.
    @ViewBuilder
    func windowSheet<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            fullScreenCover(isPresented: isPresented, onDismiss: onDismiss, content: content)
        } else {
            sheet(isPresented: isPresented, onDismiss: onDismiss, content: content)
        }
    }
}
