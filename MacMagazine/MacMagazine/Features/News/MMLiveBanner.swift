import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI
import UIComponentsLibrary

struct MMLiveBanner: View {
    @Environment(\.theme) private var theme: ThemeColor

    private var background: LinearGradient {
        let base = theme.button.primary.color ?? .accentColor
        return LinearGradient(colors: [base, base.mix(with: .black, by: 0.2)], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        NavigationLink {
            MMWebView(url: "https://macmagazine.com.br/live", cacheKey: "macmagazine_live")
        } label: {
            HStack(spacing: 12) {
                Image(systemName: AppTabs.live.icon)
                    .font(.title2)
                    .symbolEffect(.variableColor.iterative)
                VStack(alignment: .leading) {
                    HStack {
                        Text(AppTabs.live.rawValue)
                            .font(.headline)
                        liveBadge
                    }
                    Text("Acompanhe o evento da Apple!")
                        .font(.subheadline)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .foregroundStyle(.white)
            .padding()
            .background(background, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var liveBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(theme.button.destructive.color ?? .red)
                .frame(width: 8, height: 8)
            Text("AO VIVO")
                .font(.caption2.bold())
                .foregroundStyle(.black)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .glassEffect(.regular.tint(.white.opacity(0.3)), in: .capsule)
    }
}
