import SwiftUI

/// Closes a list of favorites with the button that clears it, or with a message when it is empty.
public struct FavoritesFooter: View {
    @State private var isConfirming = false

    private let kind: FavoritesKind
    private let quantity: Int
    private let clearAction: () -> Void

    public init(
        kind: FavoritesKind,
        quantity: Int,
        clearAction: @escaping () -> Void
    ) {
        self.kind = kind
        self.quantity = quantity
        self.clearAction = clearAction
    }

    public var body: some View {
        if quantity == 0 {
            ContentUnavailableView(kind.emptyMessage, systemImage: "star")
                .padding(.top, 60)
        } else {
            clearButton
        }
    }
}

private extension FavoritesFooter {
    var clearButton: some View {
        Button {
            isConfirming = true
        } label: {
            Text("Limpar os favoritos")
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
        }
        .font(.subheadline)
        .buttonStyle(.glass)
        .alert(
            "Remover \(kind.description(count: quantity)) dos favoritos?",
            isPresented: $isConfirming
        ) {
            Button("Remover", role: .destructive, action: clearAction)
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Só os itens desta lista serão removidos. Não é possível desfazer.")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
        .padding(.bottom, 40)
    }
}

#if DEBUG
#Preview {
    VStack {
        FavoritesFooter(kind: .posts, quantity: 3) {}
        FavoritesFooter(kind: .videos, quantity: 0) {}
    }
}
#endif
