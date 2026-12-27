import SwiftUI
import UIKit

public extension View {
    /// Lets the link of a card be dragged to another app or to the desktop, on the Mac and the iPad.
    @ViewBuilder
    func draggablePost(_ data: CardContent) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad, let url = URL(string: data.urlToShare) {
            onDrag {
                let provider = NSItemProvider(object: url as NSURL)
                provider.suggestedName = data.title
                return provider
            }
        } else {
            self
        }
    }
}
