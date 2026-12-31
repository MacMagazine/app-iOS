import MacMagazineLibrary
import SwiftUI

struct SubscriptionErrorText: View {
    @Environment(\.theme) private var theme: ThemeColor

    let message: String

    var body: some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(theme.button.destructive.color ?? .red)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
