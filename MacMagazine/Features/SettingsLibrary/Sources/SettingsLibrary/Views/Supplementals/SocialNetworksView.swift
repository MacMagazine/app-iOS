import MacMagazineAnalytics
import MacMagazineLibrary
import SwiftUI

struct SocialNetworksView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 8) {
            ForEach(SocialNetwork.allCases, id: \.self) { network in
                button(for: network)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private extension SocialNetworksView {
    func button(for network: SocialNetwork) -> some View {
        Button(action: {
            if let url = URL(string: network.url) {
                openURL(url)
            }
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.socialNetwork(network.rawValue).id,
                screen: AnalyticsConstants.Screen.settings.name
            ))
        },
               label: {
            Image(network.rawValue, bundle: .module)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
                .foregroundStyle(Color.primary.opacity(0.8))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        })
        .buttonStyle(.plain)
        .accessibilityLabel("MacMagazine no \(network.title)")
        .accessibilityAddTraits(.isLink)
        .accessibilityRemoveTraits(.isButton)
    }
}

#Preview {
    SocialNetworksView()
}
