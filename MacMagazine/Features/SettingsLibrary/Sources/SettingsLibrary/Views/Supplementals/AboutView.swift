import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var analytics: AnalyticsManager
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(\.openURL) private var openURL
    private let viewModel = AboutViewModel()
    @State private var isPresentingReport = false
    @State private var pendingReport: ProblemReport?

    @Binding var presentingContent: AboutViewModel.ButtonAction

    var body: some View {
        Section {
            optionsView
        } header: {
            headerView
        } footer: {
            footerView
        }
    }
}

private extension AboutView {
    @ViewBuilder
    var footerView: some View {
        VStack(spacing: 12) {
            Text("MacMagazine é um [projeto de código aberto no GitHub](https://github.com/MacMagazine/app-iOS) liderado por Cassio Rossi.")
                .font(.caption)
                .foregroundColor(theme.text.terciary.color)
                .tint(theme.button.primary.color)
                .multilineTextAlignment(.center)

            SocialNetworksView()
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, ProcessInfo.processInfo.isiOSAppOnMac ? 0 : nil)
    }
}

private extension AboutView {
    func sendPendingReport() {
        guard let report = pendingReport else { return }
        pendingReport = nil
        Task { await viewModel.send(report) }
    }

    var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Sobre")
                .font(.headline)
            Text("Versão \(Utils.appVersion ?? "")")
                .font(.subheadline)
        }
        .foregroundColor(theme.text.terciary.color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sobre. A versão do app é \(Utils.appVersion ?? "desconhecida").")
    }

    @ViewBuilder
    var optionsView: some View {
        Button(action: {
            isPresentingReport = true
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.reportProblem.id,
                screen: AnalyticsConstants.Screen.settings.name
            ))
        },
               label: {
            Text("Relatar problema/bug no app")
                .foregroundStyle(theme.main.tint.color ?? .blue)
        })
        .windowSheet(isPresented: $isPresentingReport, onDismiss: sendPendingReport) {
            ProblemReportSheet { pendingReport = $0 }
        }

        Button(action: {
            if let url = URL(string: URLs.writeReview) {
                openURL(url)
            }
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.rateApp.id,
                screen: AnalyticsConstants.Screen.settings.name
            ))
        },
               label: {
            Text("Classificar na App Store")
                .foregroundStyle(theme.main.tint.color ?? .blue)
        })

        Button(action: {
            presentingContent = .terms
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.termsConditions.id,
                screen: AnalyticsConstants.Screen.settings.name
            ))
        },
               label: {
            Text(AboutViewModel.ButtonAction.terms.title)
                .foregroundStyle(theme.main.tint.color ?? .blue)
        })

        Button(action: {
            presentingContent = .privacy
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.privacyPolicy.id,
                screen: AnalyticsConstants.Screen.settings.name
            ))
        },
               label: {
            Text(AboutViewModel.ButtonAction.privacy.title)
                .foregroundStyle(theme.main.tint.color ?? .blue)
        })
    }
}

#Preview {
    List {
        AboutView(presentingContent: .constant(.privacy))
    }
    .environment(\.theme, ThemeColor())
}
