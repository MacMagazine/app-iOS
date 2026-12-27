import SwiftUI
import UtilityLibrary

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
        UtilityLibrary.ShareButton(title: title, url: url)
            .font(.system(size: 15))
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
