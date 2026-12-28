import SwiftUI

/// Help items for the menu bar of the Mac and the iPad.
public struct HelpMenuButtons: View {
    /// The mail form keeps a weak reference to its delegate, which lives here.
    private static let about = AboutViewModel()

    public init() {}

    public var body: some View {
        Button("MacMagazine na web") { open(URLs.main) }
        Button("Relatar problema/bug no app…", action: Self.about.composeMessage)

        Divider()

        Button(AboutViewModel.ButtonAction.terms.title) { open(URLs.terms) }
        Button(AboutViewModel.ButtonAction.privacy.title) { open(URLs.privacy) }
    }

    /// `Link` does nothing when used in the menu bar.
    private func open(_ address: String) {
        guard let url = URL(string: address) else { return }
        UIApplication.shared.open(url)
    }
}
