import SwiftUI

/// Gives the content back the size it has on an iPad, times the zoom the user picked.
///
/// macOS draws iPad apps at 77% of their size, which makes card texts too small to read comfortably, and it
/// ignores Dynamic Type there, so sizes have to be scaled explicitly.
@MainActor
public enum ContentScale {
    private static let macCompensation: CGFloat = 1.3

    public static var factor: CGFloat {
        guard ContentZoom.isAvailable else { return 1 }
        return (ProcessInfo.processInfo.isiOSAppOnMac ? macCompensation : 1) * ContentZoom.shared.level
    }

    /// Width to use when picking a layout, so that larger content gets proportionally fewer columns.
    public static func layoutWidth(for width: CGFloat) -> CGFloat {
        layoutWidth(for: width, factor: factor)
    }

    static func layoutWidth(for width: CGFloat, factor: CGFloat) -> CGFloat {
        width / factor
    }
}

@MainActor
public extension Font {
    var contentScaled: Font {
        ContentScale.factor == 1 ? self : scaled(by: ContentScale.factor)
    }
}
