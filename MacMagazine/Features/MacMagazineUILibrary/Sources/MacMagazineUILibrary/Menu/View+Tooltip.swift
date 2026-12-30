import SwiftUI
import UIKit

public extension View {
    /// Tells what a button does when the pointer rests on it, on the Mac and the iPad.
    @ViewBuilder
    func tooltip(_ text: String) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            // `help` is also read as a hint by VoiceOver, repeating the label of the button.
            help(text).accessibilityHint(Text(verbatim: ""))
        } else {
            self
        }
    }
}
