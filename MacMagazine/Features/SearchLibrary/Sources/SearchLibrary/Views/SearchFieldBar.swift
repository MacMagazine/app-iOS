import SwiftUI

/// Places the search field above the content when the sidebar isn't there to offer one.
struct SearchFieldBar: ViewModifier {
    @Bindable var viewModel: SearchViewModel
    @FocusState.Binding var isFocused: Bool

    let topPadding: CGFloat
    let isVisible: Bool

    init(viewModel: SearchViewModel, isFocused: FocusState<Bool>.Binding, topPadding: CGFloat, isVisible: Bool) {
        self.viewModel = viewModel
        _isFocused = isFocused
        self.topPadding = topPadding
        self.isVisible = isVisible
    }

    func body(content: Content) -> some View {
        if isVisible {
            content
                .safeAreaBar(edge: .top, spacing: 10) {
                    SearchField(
                        text: $viewModel.searchText,
                        isFocused: $isFocused,
                        prompt: "Buscar notícias, vídeos e podcasts",
                        onSubmit: { viewModel.performSearch(debounce: false) }
                    )
                    .padding(.horizontal)
                    .padding(.top, topPadding)
                }
                .toolbarVisibility(.hidden, for: .navigationBar)
                .onChange(of: viewModel.shouldFocusSearchField, initial: true) { _, isRequested in
                    guard isRequested else { return }
                    viewModel.shouldFocusSearchField = false
                    isFocused = true
                }
        } else {
            content
        }
    }
}
