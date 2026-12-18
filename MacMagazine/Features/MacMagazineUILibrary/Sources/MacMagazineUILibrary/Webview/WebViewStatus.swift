import MacMagazineLibrary
import SwiftUI

enum WebViewStatus: Equatable {
    case idle
    case loading
    case error(WebViewFailure)
    case done
}

struct WebViewStatusOverlay: View {
    @Environment(\.theme) private var theme: ThemeColor

    let status: WebViewStatus
    var retryAction: (() -> Void)?

    var body: some View {
        switch status {
        case .loading:
            ProgressView()
                .accessibilityLabel("Carregando conteúdo")
        case let .error(failure):
            ContentUnavailableView {
                Label(failure.title, systemImage: failure.systemImage)
            } description: {
                Text(failure.message)
            } actions: {
                if let retryAction {
                    Button("Tentar novamente", action: retryAction)
                        .buttonStyle(.borderedProminent)
                        .tint(theme.button.primary.color)
                }
            }
        default: EmptyView()
        }
    }
}
