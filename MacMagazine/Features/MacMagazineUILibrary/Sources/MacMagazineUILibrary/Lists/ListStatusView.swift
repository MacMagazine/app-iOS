import MacMagazineLibrary
import SwiftUI

// MARK: - List Status

/// What a list shows in place of its content, or above it.
public enum ListStatus: Equatable {
    case hidden
    case loading
    case empty(title: String, message: String, systemImage: String)
    case failure
    case refreshFailed(reason: String)

    public init(status: APIStatus, favorite: Bool, isSearching: Bool, quantity: Int) {
        if status == .loading {
            self = .loading
        } else if favorite || isSearching {
            if quantity == 0 {
                self = favorite
                    ? .empty(title: "Favoritos", message: "Nenhum conteúdo favoritado.", systemImage: "star.fill")
                    : .empty(title: "Busca",
                             message: "Nenhum conteúdo encontrado.",
                             systemImage: "exclamationmark.magnifyingglass")
            } else if let reason = status.reason {
                self = .refreshFailed(reason: reason)
            } else {
                self = .hidden
            }
        } else {
            self = quantity == 0 ? .failure : .hidden
        }
    }
}

// MARK: - List Status View

public struct ListStatusView: View {
    @Environment(\.theme) private var theme: ThemeColor

    private let status: ListStatus
    private let retryAction: (() -> Void)?

    public init(status: ListStatus, retryAction: (() -> Void)? = nil) {
        self.status = status
        self.retryAction = retryAction
    }

    public var body: some View {
        switch status {
        case .hidden:
            EmptyView()
        case .loading:
            ProgressView()
                .padding(.vertical, 20)
                .accessibilityLabel("Carregando conteúdo")
        case let .empty(title, message, systemImage):
            ContentUnavailableView {
                Label(title, systemImage: systemImage)
            } description: {
                Text(message)
            } actions: {
                retryButton
            }
        case .failure:
            ContentUnavailableView {
                Label("Não foi possível carregar", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Não há conteúdo disponível ou a conexão falhou. Tente novamente.")
            } actions: {
                retryButton
            }
        case let .refreshFailed(reason):
            ContentUnavailableView {
                Label("Ocorreu um erro", systemImage: "exclamationmark.triangle")
            } description: {
                Text(reason)
            } actions: {
                retryButton
            }
        }
    }

    @ViewBuilder
    private var retryButton: some View {
        if let retryAction {
            Button("Tentar novamente", action: retryAction)
                .buttonStyle(.borderedProminent)
                .tint(theme.button.primary.color)
        }
    }
}

#if DEBUG
#Preview {
    VStack {
        ListStatusView(status: .failure, retryAction: {})
        ListStatusView(status: .empty(title: "Favoritos", message: "Nenhum conteúdo favoritado.", systemImage: "star.fill"))
    }
    .environment(\.theme, ThemeColor())
}
#endif
