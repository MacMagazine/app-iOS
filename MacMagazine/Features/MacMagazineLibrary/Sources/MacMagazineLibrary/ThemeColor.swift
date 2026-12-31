import SwiftUI

/// The colors of the app, as names in the asset catalog. Each one resolves for light and dark mode.
public struct ThemeColor: Sendable {
    public struct Main: Sendable {
        public let background: String
        public let navigation: String
        public let tint: String
    }

    public struct Background: Sendable {
        public let background: String
    }

    public struct Label: Sendable {
        public let primary: String
        public let secondary: String
        public let terciary: String
    }

    public struct Control: Sendable {
        public let primary: String
        public let secondary: String
        public let terciary: String
        public let destructive: String
    }

    public let main = Main(background: "MMGrey6", navigation: "MMBlack90", tint: "MMBlueWhite")
    public let secondary = Background(background: "MMWhiteBlack")
    public let tertiary = Background(background: "MMDarkGreyWhite")
    public let text = Label(primary: "MMBlueWhite", secondary: "MMWhiteGrey6", terciary: "MMLessDarkGreyWhite")
    public let button = Control(
        primary: "MMBlue",
        secondary: "MMWhiteGray3",
        terciary: "MMGray6Gray3",
        destructive: "TabascoDracula"
    )
    public let web = Background(background: "MMWeb")
    public let progress = Background(background: "MMRed")

    public init() {}
}

extension String {
    public var color: Color? { Color(self, bundle: .module) }
}

extension EnvironmentValues {
    @Entry public var theme: ThemeColor = ThemeColor()
}
