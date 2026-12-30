import MacMagazineLibrary
import SwiftUI
import UIComponentsLibrary

struct RecentSearchesView: View {
    @Environment(\.theme) private var theme: ThemeColor
    @State private var isConfirmingClear = false

    let searches: [RecentSearchDB]
    let fieldInsets: SearchFieldInsets
    let onSelect: (RecentSearchDB) -> Void
    let onClear: () -> Void
    let onRemove: (RecentSearchDB) -> Void

    var body: some View {
        if !searches.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Recentes")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Limpar") { isConfirmingClear = true }
                        .font(.subheadline)
                        .tint(theme.button.primary.color)
                        .alert("Limpar buscas recentes?", isPresented: $isConfirmingClear) {
                            Button("Limpar", role: .destructive) { onClear() }
                            Button("Cancelar", role: .cancel) { }
                        } message: {
                            Text("Todas as buscas recentes serão removidas.")
                        }
                        .accessibilityLabel("Limpar buscas recentes")
                }
                .padding(.leading, fieldInsets.leading - 2)
                .padding(.trailing, fieldInsets.trailing - 1.5)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(searches) { search in
                            Button {
                                onSelect(search)
                            } label: {
                                Text(search.query)
                                .lineLimit(1)
                                .font(.headline)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .glassEffect(.clear, in: .capsule)
                            .contextMenu {
                                Button(role: .destructive) {
                                    onRemove(search)
                                } label: {
                                    Label("Remover", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(.leading, fieldInsets.leading - 1)
                    .padding(.trailing, fieldInsets.leading)
                }
                // Touching the edge makes the row extend under the iPad sidebar, which can
                // shift the chips by the sidebar's width.
                .padding(.leading, 1)
            }
        }
    }
}
