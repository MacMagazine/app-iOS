import SwiftUI

/// Round glass share button shown on top of a card.
public struct CardShareButton: View {
    private let title: String
    private let text: String

    public init(title: String, text: String) {
        self.title = title
        self.text = text
    }

    public var body: some View {
        ShareLink(item: text, subject: Text(title)) {
            Image(systemName: "square.and.arrow.up")
                // The glyph's weight sits low; this centers it optically in the circle.
                .offset(y: -1)
                .buttonWithGlassEffect()
        }
        .accessibilityLabel("Compartilhar oferta")
    }
}

public struct ShareButton: View {
    let title: String
    let url: URL

    public init?(
        title: String,
        url: String,
    ) {
        guard let url = URL(string: url) else { return nil }
        self.url = url
        self.title = title
    }

    public var body: some View {
        ShareLink(item: url, subject: Text(title)) {
            Image(systemName: "square.and.arrow.up")
        }
        .accessibilityLabel("Compartilhar")
        .font(.subheadline)
        .tooltip("Compartilhar")
    }
}

public extension ShareButton {
    /// `square.and.arrow.up` keeps most of its weight in the lower box, so a glyph that is
    /// geometrically centered still reads low inside a circle; nudge it up to center it optically.
    func opticallyCentered() -> some View {
        offset(y: -1)
    }
}
