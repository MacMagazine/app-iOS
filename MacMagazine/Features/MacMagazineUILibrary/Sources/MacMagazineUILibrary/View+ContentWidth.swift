import SwiftUI

public extension View {
    /// Tells the width of the view when it first appears and whenever it changes.
    func contentWidth(onUpdate: @escaping (CGFloat) -> Void) -> some View {
        onGeometryChange(for: CGFloat.self, of: \.size.width) { onUpdate($0) }
    }
}
