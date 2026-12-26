import MacMagazineLibrary
import SwiftUI

public struct ClearFavoritesButton: View {
    public enum Kind: Sendable {
        case posts
        case podcasts
        case videos

        func description(count: Int) -> String {
            switch self {
            case .posts: count == 1 ? "1 post" : "\(count) posts"
            case .podcasts: count == 1 ? "1 podcast" : "\(count) podcasts"
            case .videos: count == 1 ? "1 vídeo" : "\(count) vídeos"
            }
        }
    }

    @Environment(\.theme) private var theme: ThemeColor
    @State private var isConfirming = false

    private let kind: Kind
    private let count: Int
    private let action: () -> Void

    public init(
        kind: Kind,
        count: Int,
        action: @escaping () -> Void
    ) {
        self.kind = kind
        self.count = count
        self.action = action
    }

    public var body: some View {
        Button("Limpar todos os favoritos", systemImage: "star.slash", role: .destructive) {
            isConfirming = true
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .tint(theme.button.destructive.color)
        .alert(
            "Remover \(kind.description(count: count)) dos favoritos?",
            isPresented: $isConfirming
        ) {
            Button("Remover todos", role: .destructive, action: action)
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Só os itens desta lista serão removidos. Não é possível desfazer.")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
    }
}

#if DEBUG
#Preview {
    ClearFavoritesButton(kind: .posts, count: 3) {}
        .environment(\.theme, ThemeColor())
}
#endif
