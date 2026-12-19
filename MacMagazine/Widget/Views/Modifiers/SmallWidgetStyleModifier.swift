import SwiftUI
import WidgetKit

extension View {
    func smallWidgetStyle(image: Image?) -> some View {
        modifier(SmallWidgetStyleModifier(image: image))
    }
}

private struct SmallWidgetStyleModifier: ViewModifier {
    @Environment(\.widgetRenderingMode) var renderingMode
    let image: Image?

    private var overlayGradient: some View {
        LinearGradient(
            colors: [
                .black.opacity(0.05),
                .black.opacity(0.80)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    @ViewBuilder
    private var background: some View {
        if let image {
            image.resizable().scaledToFill()
        } else {
            Color.gray
        }
    }

    func body(content: Content) -> some View {
        if renderingMode == .accented {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .containerBackground(Color.clear, for: .widget)

        } else {
            content
                .background(overlayGradient)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .background(background)
                .containerBackground(Color.clear, for: .widget)
                .colorScheme(.dark)
        }
    }
}
