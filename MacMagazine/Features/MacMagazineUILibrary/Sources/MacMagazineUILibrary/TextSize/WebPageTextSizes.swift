import Foundation
import SwiftUI
import WebKit

/// Text size each page was last loaded with. Cached pages outlive the views that show them.
@MainActor
final class WebPageTextSizes {
    static let shared = WebPageTextSizes()

    private let sizes = NSMapTable<WebPage, Box>.weakToStrongObjects()

    func size(of page: WebPage) -> DynamicTypeSize? {
        sizes.object(forKey: page)?.size
    }

    func set(_ size: DynamicTypeSize, for page: WebPage) {
        sizes.setObject(Box(size), forKey: page)
    }
}

private final class Box {
    let size: DynamicTypeSize

    init(_ size: DynamicTypeSize) { self.size = size }
}
