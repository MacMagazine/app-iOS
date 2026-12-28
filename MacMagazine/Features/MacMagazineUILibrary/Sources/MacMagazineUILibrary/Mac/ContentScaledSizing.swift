import SwiftUI

/// The size the system gives to a form, times the zoom of the content, so that larger content does not get
/// less room.
struct ContentScaledSizing: PresentationSizing {
    let factor: CGFloat

    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        let size = FormPresentationSizing.form.proposedSize(for: root, context: context)
        return ProposedViewSize(width: size.width.map { $0 * factor }, height: size.height.map { $0 * factor })
    }
}
