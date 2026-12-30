import Foundation
import SwiftUI
import UIComponentsLibrary

public struct ThemeColor: Themeable {
	public let main = MainColor(background: "MMGrey6",
								navigation: "MMBlack90",
								tint: "MMBlueWhite",
								shadow: "")

	public let secondary = SecondaryColor(background: "MMWhiteBlack")
	public let tertiary = SecondaryColor(background: "MMDarkGreyWhite")

	public let text = TextColor(primaryTab: "",
								primary: "MMBlueWhite",
								secondary: "MMWhiteGrey6",
								terciary: "MMLessDarkGreyWhite",
								error: "")

	public let button = ButtonColor(primary: "MMBlue",
									secondary: "MMWhiteGray3",
									terciary: "MMGray6Gray3",
									destructive: "TabascoDracula")

    public let web = SecondaryColor(background: "MMWeb")
    public let progress = SecondaryColor(background: "MMRed")

    public init() {}
}

extension String {
	public var color: Color? { Color(self, bundle: .module) }
}

extension EnvironmentValues {
    @Entry public var theme: ThemeColor = ThemeColor()
}
