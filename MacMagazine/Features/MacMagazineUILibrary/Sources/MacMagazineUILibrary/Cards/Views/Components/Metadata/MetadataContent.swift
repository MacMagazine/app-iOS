import SwiftUI

public struct MetadataContent: View {
    /// Between two of these side by side, wide enough to tell which icon belongs to which text.
    static let groupSpacing: CGFloat = 14

    let image: String
    let text: String

    public init(image: String, text: String) {
        self.image = image
        self.text = text
    }

    public var body: some View {
        Label(text, systemImage: image)
            .labelIconToTitleSpacing(4)
    }
}
