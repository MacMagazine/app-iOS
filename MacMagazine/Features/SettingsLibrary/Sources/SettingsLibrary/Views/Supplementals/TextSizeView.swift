import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI

struct TextSizeView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Bindable private var preferences = TextSizePreferences.shared

    var body: some View {
        if TextSizePreferences.isAvailable {
            Section {
                Toggle("Usar tamanho do sistema", isOn: $preferences.usesSystemSize)
                    .tint(theme.button.primary.color)
                sizeSlider
            } header: {
                headerView
            }
            .onChange(of: preferences.usesSystemSize) { _, value in
                track(.systemTextSize("\(value)"))
            }
        }
    }
}

private extension TextSizeView {
    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Tamanho do texto")
                .font(.headline)
            Text("Ajuste o tamanho do texto no aplicativo")
                .font(.caption)
        }
        .foregroundColor(theme.text.terciary.color)
        .accessibilityElement(children: .combine)
    }

    var sizeSlider: some View {
        Slider(value: position, in: 0...Double(preferences.availableSizes.count - 1), step: 1) {
            Text("Tamanho do texto")
        } minimumValueLabel: {
            letter(size: 14)
        } maximumValueLabel: {
            letter(size: 24)
        } onEditingChanged: { isEditing in
            if !isEditing { track(.textSize("\(preferences.size)")) }
        }
        .tint(theme.button.primary.color)
        .disabled(preferences.usesSystemSize)
        .accessibilityValue("\(Int(position.wrappedValue) + 1) de \(preferences.availableSizes.count)")
    }

    /// The letters show the ends of the scale, so they stay the same whatever the size picked.
    func letter(size: CGFloat) -> some View {
        Text("A")
            .font(.system(size: size))
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }

    var position: Binding<Double> {
        Binding(
            get: { Double(preferences.availableSizes.firstIndex(of: preferences.size) ?? 0) },
            set: { preferences.select(at: Int($0.rounded())) }
        )
    }

    func track(_ button: AnalyticsConstants.ButtonID) {
        analytics.track(.buttonTap(
            buttonId: button.id,
            screen: AnalyticsConstants.Screen.settingsAppearance.name
        ))
    }
}

#if DEBUG
#Preview {
    List {
        TextSizeView()
    }
    .environment(\.theme, ThemeColor())
}
#endif
