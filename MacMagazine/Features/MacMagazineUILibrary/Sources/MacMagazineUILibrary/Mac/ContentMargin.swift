import SwiftUI
import UIComponentsLibrary

/// Side margins of the content, wider on a Mac so that it does not touch the edges of the window.
public enum ContentMargin {
    /// Margins of the page of a post, in CSS. Text needs more room around it than cards.
    static let css = "clamp(20px, 5vw, 120px)"

    /// The lists already leave this much around their cards.
    private static let list: CGFloat = 16
    private static let limits: ClosedRange<CGFloat> = 20...72
    private static let share: CGFloat = 0.03

    /// What a Mac adds to the margins of the lists.
    public static func extra(for width: CGFloat) -> CGFloat {
        extra(for: width, isOnMac: ProcessInfo.processInfo.isiOSAppOnMac)
    }

    static func extra(for width: CGFloat, isOnMac: Bool) -> CGFloat {
        guard isOnMac else { return 0 }
        return min(max(width * share, limits.lowerBound), limits.upperBound) - list
    }
}

public extension View {
    /// Gives the scrollable content inside this view the side margins of a Mac window.
    @ViewBuilder
    func macContentMargins() -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            modifier(MacContentMarginsModifier())
        } else {
            self
        }
    }
}

private struct MacContentMarginsModifier: ViewModifier {
    @State private var width = CGFloat.zero

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, ContentMargin.extra(for: width), for: .scrollContent)
            .contentWidth { width = $0 }
    }
}
