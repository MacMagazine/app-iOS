import SwiftUI

public extension Font {
    /// The font of the titles on the site, for titles of posts, offers, videos and podcasts.
    ///
    /// Each target lists the file in `UIAppFonts`. Everything else in the app uses the system font.
    static func contentTitle(_ style: Font.TextStyle) -> Font {
        .custom(ContentTitleFont.name, size: ContentTitleFont.size(for: style), relativeTo: style)
    }
}

enum ContentTitleFont {
    static let name = "MMTitulos-SemiBold"

    /// Its letters are smaller than those of the system font. The site makes the same adjustment.
    private static let sizeAdjustment: CGFloat = 1.1

    static func size(for style: Font.TextStyle) -> CGFloat {
        systemSize(for: style) * sizeAdjustment
    }

    /// Sizes of the system font at the default text size.
    private static func systemSize(for style: Font.TextStyle) -> CGFloat {
#if os(watchOS)
        switch style {
        case .title2: 27
        case .title3: 19
        case .callout, .subheadline: 15
        default: 16
        }
#else
        switch style {
        case .title2: 22
        case .title3: 20
        case .callout: 16
        case .subheadline: 15
        default: 17
        }
#endif
    }
}
