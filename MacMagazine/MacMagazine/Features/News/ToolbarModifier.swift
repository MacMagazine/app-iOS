import MacMagazineLibrary
import SwiftUI

enum ToolbarType: Equatable {
    case compact
    case normal
}

extension View {
    func toolbar<Menu: View, Options: View>(
        type: ToolbarType,
        title: String = "Notícias",
        menu: Menu,
        options: Options
    ) -> some View {
        modifier(ToolbarModifier(
            type: type,
            title: title,
            menu: menu,
            options: options
        ))
    }
}

private struct ToolbarModifier<Menu: View, Options: View>: ViewModifier {
    let type: ToolbarType
    let title: String
    let menu: Menu
    let options: Options

    @Environment(\.isSidebarVisible) private var isSidebarVisible

    func body(content: Content) -> some View {
        switch type {
        case .compact:
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(isSidebarVisible ? .inline : .large)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        menu
                    }
                    .sharedBackgroundVisibility(.hidden)
                }

        case .normal:
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        options
                    }
                    .sharedBackgroundVisibility(.hidden)
                    ToolbarItem(placement: .primaryAction) {
                        menu
                    }
                    .sharedBackgroundVisibility(.hidden)
                }
        }
    }
}
