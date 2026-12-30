import SwiftUI

/// Search field at the top of the search tab.
///
/// The system field can only sit at the very top when it starts collapsed into a toolbar button.
/// It then has to be expanded after the tab opens, moving everything on the screen. This one is
/// there, at its final size, from the first frame.
struct SearchField: View {
    @Binding var text: String
    @FocusState.Binding var isFocused: Bool

    let prompt: String
    let onSubmit: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .fontWeight(.medium)
                .accessibilityHidden(true)

            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(Color(.secondaryLabel)))
                .focused($isFocused)
                .submitLabel(.search)
                .onSubmit(onSubmit)
                .autocorrectionDisabled()
                .accessibilityAddTraits(.isSearchField)

            if !text.isEmpty {
                clearButton
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, text.isEmpty ? 12 : 2)
        .frame(minHeight: 44)
        .contentShape(.capsule)
        .onTapGesture { isFocused = true }
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private var clearButton: some View {
        Button {
            text = ""
            isFocused = true
        } label: {
            Image(systemName: "xmark.circle.fill")
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Limpar texto")
    }
}
