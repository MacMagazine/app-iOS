import SwiftUI

public extension View {
    /// Fades the content into the navigation bar as it scrolls under it.
    @ViewBuilder
    func softTopEdgeEffect() -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            scrollEdgeEffectHidden(true, for: .top)
                .macSoftTopEdge()
        } else {
            scrollEdgeEffectStyle(.soft, for: .top)
        }
    }

    @ViewBuilder
    internal func macSoftTopEdge() -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            overlay { MacSoftTopEdge() }
        } else {
            self
        }
    }
}

/// macOS ignores the soft style in iPad apps and always draws a band with a hard edge.
private struct MacSoftTopEdge: View {
    private static let fade: CGFloat = 28

    var body: some View {
        GeometryReader { proxy in
            let barHeight = proxy.safeAreaInsets.top
            let height = barHeight + Self.fade
            Rectangle()
                .fill(.ultraThinMaterial)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: barHeight / height * 0.6),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .frame(height: height)
                .offset(y: -barHeight)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
