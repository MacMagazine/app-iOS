import MacMagazineAnalytics
import SwiftUI

/// Grows the full player out of the mini player and back. A Mac only fades the sheets of iPad apps in and out,
/// ignoring the transitions they ask for, so the cover appears without any animation and draws its own.
struct ExpandingPlayerModifier: ViewModifier {
    let manager: PodcastPlayerManager
    let analytics: AnalyticsManager

    @State private var isPresented = false
    @State private var sourceFrame: CGRect = .zero

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(ExpandingPlayerSourceKey.self) { frame in
                if let frame { sourceFrame = frame }
            }
            .onChange(of: manager.isFullscreen) { _, isFullscreen in
                if isFullscreen { present(true) }
            }
            .fullScreenCover(isPresented: $isPresented, onDismiss: { manager.isFullscreen = false }, content: {
                ExpandingPlayerView(manager: manager, sourceFrame: sourceFrame) { present(false) }
                    .environmentObject(analytics)
                    .presentationBackground(.clear)
                    .interactiveDismissDisabled()
            })
    }

    private func present(_ value: Bool) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { isPresented = value }
    }
}

extension View {
    func expandingPlayerSource(isExpanded: Bool) -> some View {
        modifier(ExpandingPlayerSourceModifier(isExpanded: isExpanded))
    }
}

private struct ExpandingPlayerSourceModifier: ViewModifier {
    let isExpanded: Bool

    private var isHidden: Bool { isExpanded && ProcessInfo.processInfo.isiOSAppOnMac }

    func body(content: Content) -> some View {
        content
            .opacity(isHidden ? 0 : 1)
            .animation(.easeOut(duration: 0.15), value: isHidden)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(key: ExpandingPlayerSourceKey.self, value: proxy.frame(in: .global))
                }
            }
    }
}

private struct ExpandingPlayerSourceKey: PreferenceKey {
    static let defaultValue: CGRect? = nil

    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) {
        value = value ?? nextValue()
    }
}

private struct ExpandingPlayerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let manager: PodcastPlayerManager
    let sourceFrame: CGRect
    let onCollapse: () -> Void

    @State private var isExpanded = false

    var body: some View {
        GeometryReader { proxy in
            let expandedFrame = ExpandingPlayerLayout.expandedFrame(in: proxy.size)
            let frame = isExpanded || reduceMotion ? expandedFrame : sourceFrame

            Color.black
                .opacity(isExpanded ? 0.2 : 0)
                .contentShape(Rectangle())
                .onTapGesture { manager.isFullscreen = false }
                .accessibilityHidden(true)

            FullPlayerView(playerManager: manager, backgroundGradientStyle: .fourTone)
                .frame(width: expandedFrame.width, height: expandedFrame.height)
                .scaleEffect(frame.width / expandedFrame.width, anchor: .top)
                .frame(width: frame.width, height: frame.height, alignment: .top)
                .clipShape(.rect(cornerRadius: ExpandingPlayerLayout.cornerRadius))
                .shadow(color: .black.opacity(isExpanded ? 0.3 : 0), radius: 30, y: 10)
                .animation(isExpanded ? .easeOut(duration: 0.15) : .easeIn(duration: 0.15).delay(0.2)) {
                    $0.opacity(isExpanded ? 1 : 0)
                }
                .position(x: frame.midX, y: frame.midY)
        }
        .ignoresSafeArea()
        .accessibilityAction(.escape) { manager.isFullscreen = false }
        .onAppear {
            withAnimation(.smooth(duration: 0.4)) { isExpanded = true }
        }
        .onChange(of: manager.isFullscreen) { _, isFullscreen in
            withAnimation(.smooth(duration: 0.35)) {
                isExpanded = isFullscreen
            } completion: {
                if !manager.isFullscreen { onCollapse() }
            }
        }
    }
}
