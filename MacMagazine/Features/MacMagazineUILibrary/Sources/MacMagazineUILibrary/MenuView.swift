import MacMagazineLibrary
import SwiftUI

public struct MenuView<T: Hashable>: View where T: RawRepresentable, T.RawValue: StringProtocol {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.theme) private var theme: ThemeColor
    @Binding private var selected: T
    private var menu: [T]
    private let fillsWidth: Bool

    public var body: some View {
        if fillsWidth {
            ViewThatFits(in: .horizontal) {
                // Only fits on wide screens, where spreading the options would leave them too far apart.
                scrollingMenu
                    .frame(minWidth: 500)
                filledMenu(padding: 20)
                filledMenu(padding: 16)
                scrollingMenu
            }
        } else {
            scrollingMenu
        }
    }

    /// - Parameter fillsWidth: Spreads the options from edge to edge when they all fit without scrolling.
    ///   Wide screens keep them together at the leading edge.
    public init(menu: [T],
                selected: Binding<T>,
                fillsWidth: Bool = false) {
        self.menu = menu
        self.fillsWidth = fillsWidth
        _selected = selected
    }
}

private extension MenuView {
    var spacing: CGFloat { 6 }

    func filledMenu(padding: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            ForEach(menu, id: \.self) { option in
                if option != menu.first {
                    Spacer(minLength: spacing)
                }
                button(for: option, padding: padding)
            }
        }
    }

    var scrollingMenu: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: spacing) {
                ForEach(menu, id: \.self) { option in
                    button(for: option)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    func button(for option: T, padding: CGFloat = 20) -> some View {
        Button(action: { selected = option },
               label: {
            Group {
                if let icon = (option as? News)?.icon, !icon.isEmpty {
                    Label(option.rawValue, systemImage: icon)
                } else {
                    Text(option.rawValue)
                }
            }
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
        })
        .padding(.horizontal, padding)
        .padding(.vertical, 10)
        .glassEffect(effect(selected: selected == option), in: .capsule)
        .accessibilityAddTraits(selected == option ? .isSelected : [])
    }

    func effect(selected: Bool) -> Glass {
        return switch colorScheme {
        case .dark:
            selected ? .clear.tint(Color.white.opacity(0.3)) : .clear
        default:
            selected ? .clear : .clear.tint(Color.gray.opacity(0.3))
        }
    }
}
