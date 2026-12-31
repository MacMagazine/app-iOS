import AnalyticsLibrary
import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct TabBarPreferencesView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(TabBarPreferences.self) private var tabBarPreferences

    var body: some View {
        @Bindable var tabBarPreferences = tabBarPreferences

        if !shouldUseSidebar {
            Section {
                Toggle("Apenas ícones", isOn: $tabBarPreferences.showsOnlyIcons)
                    .tint(theme.button.primary.color)
            }
            .onChange(of: tabBarPreferences.showsOnlyIcons) { _, value in
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.tabBarOnlyIcons("\(value)").id,
                    screen: AnalyticsConstants.Screen.settingsAppearance.name
                ))
            }
        }
    }
}

#if DEBUG
#Preview {
    List {
        TabBarPreferencesView()
    }
    .environment(\.theme, ThemeColor())
    .environment(TabBarPreferences())
}
#endif
