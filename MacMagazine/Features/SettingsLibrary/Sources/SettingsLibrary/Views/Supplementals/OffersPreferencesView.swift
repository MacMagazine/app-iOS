import AnalyticsLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct OffersPreferencesView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(OffersBadge.self) private var offersBadge

    var body: some View {
        @Bindable var offersBadge = offersBadge

        Section {
            Toggle("Contador de novos posts", isOn: $offersBadge.isEnabled)
                .tint(theme.button.primary.color)
        } header: {
            Text("Ofertas")
                .font(.headline)
                .foregroundColor(theme.text.terciary.color)
        }
        .onChange(of: offersBadge.isEnabled) { _, value in
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.offersBadge("\(value)").id,
                screen: AnalyticsConstants.Screen.settingsPosts.name
            ))
        }
    }
}

#if DEBUG
#Preview {
    List {
        OffersPreferencesView()
    }
    .environment(\.theme, ThemeColor())
    .environment(OffersBadge())
}
#endif
