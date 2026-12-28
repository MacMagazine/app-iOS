import SwiftUI

extension View {
    /// A sheet that slides up from the bottom of the window. A Mac only fades the sheets of iPad apps in and
    /// out, so there the cover appears without any animation and draws its own.
    @ViewBuilder
    func slidingSheet<SheetContent: View>(
        isPresented: Bool,
        size: CGSize,
        onDismiss: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> SheetContent
    ) -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            modifier(SlidingSheetModifier(
                isPresented: isPresented,
                size: size,
                onDismiss: onDismiss,
                sheetContent: content
            ))
        } else {
            sheet(isPresented: Binding(get: { isPresented }, set: { if !$0 { onDismiss() } }), content: content)
        }
    }
}

private struct SlidingSheetModifier<SheetContent: View>: ViewModifier {
    let isPresented: Bool
    let size: CGSize
    let onDismiss: () -> Void
    @ViewBuilder let sheetContent: () -> SheetContent

    @State private var isCoverPresented = false

    func body(content: Content) -> some View {
        content
            .onChange(of: isPresented) { _, isPresented in
                if isPresented { presentCover(true) }
            }
            .fullScreenCover(isPresented: $isCoverPresented, onDismiss: onDismiss, content: {
                SlidingSheetView(
                    isPresented: isPresented,
                    size: size,
                    onDismiss: onDismiss,
                    onHidden: { presentCover(false) },
                    content: sheetContent
                )
                .presentationBackground(.clear)
                .interactiveDismissDisabled()
            })
    }

    private func presentCover(_ value: Bool) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { isCoverPresented = value }
    }
}

private struct SlidingSheetView<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isPresented: Bool
    let size: CGSize
    let onDismiss: () -> Void
    let onHidden: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var isVisible = false

    var body: some View {
        GeometryReader { proxy in
            let size = SlidingSheetLayout.size(size, in: proxy.size)
            let hiddenOffset = reduceMotion ? 0 : SlidingSheetLayout.hiddenOffset(of: size, in: proxy.size)

            Color.black
                .opacity(isVisible ? 0.2 : 0)
                .contentShape(Rectangle())
                .onTapGesture(perform: onDismiss)
                .accessibilityHidden(true)

            content()
                .frame(width: size.width, height: size.height)
                .background(Color(.systemBackground))
                .clipShape(.rect(cornerRadius: SlidingSheetLayout.cornerRadius))
                .shadow(color: .black.opacity(0.3), radius: 30, y: 10)
                .opacity(isVisible || !reduceMotion ? 1 : 0)
                .offset(y: isVisible ? 0 : hiddenOffset)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape, onDismiss)
        .onAppear {
            withAnimation(.smooth(duration: 0.45)) { isVisible = true }
        }
        .onChange(of: isPresented) { _, isPresented in
            withAnimation(.smooth(duration: 0.35)) {
                isVisible = isPresented
            } completion: {
                if !isVisible { onHidden() }
            }
        }
    }
}
