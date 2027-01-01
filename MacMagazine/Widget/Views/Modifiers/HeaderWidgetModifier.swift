import SwiftUI
import WidgetKit

extension View {
    func header(title: String, spacing: CGFloat) -> some View {
        modifier(HeaderWidgetModifier(title: title, spacing: spacing))
    }

    /// The logo images are drawn at their exact size, since WidgetKit reduces larger ones without smoothing.
    /// They include room for the soft edge and the shadow, which this takes out of the layout.
    func widgetLogoMargins() -> some View {
        padding(EdgeInsets(top: -2, leading: -4, bottom: -6, trailing: -4))
    }
}

private struct HeaderWidgetModifier: ViewModifier {
    @Environment(\.widgetRenderingMode) var renderingMode
    let title: String
    let spacing: CGFloat

    var logo: String {
        if renderingMode == .accented {
            "macmagazine_clear"
        } else {
            "macmagazine"
        }
    }

    func body(content: Content) -> some View {
        VStack(spacing: spacing) {
            HStack(spacing: 0) {
                Image(logo)
                    .widgetAccentedRenderingMode(.fullColor)
                    .widgetLogoMargins()
                Spacer()
            }
            content
        }
        .padding()
    }
}
