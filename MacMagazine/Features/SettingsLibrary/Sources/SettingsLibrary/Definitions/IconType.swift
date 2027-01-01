import Foundation
import SwiftData

enum IconType: String, CaseIterable, Codable {
	case normal
	case normalDark
	case alternative
	case alternativeDark

	/// Name of the alternate icon; `nil` is the app's primary icon.
	var appIcon: String? {
		switch self {
		case .normal: nil
		case .normalDark: "mm_icon_normal_dark"
		case .alternative: "mm_icon_inverted"
		case .alternativeDark: "mm_icon_inverted_dark"
		}
	}

	/// Settings sync through iCloud with app versions that only know these two values
	/// and can't decode any other.
	var synced: IconType {
		switch self {
		case .normal, .normalDark: .normal
		case .alternative, .alternativeDark: .alternative
		}
	}

	var accessibilityText: String {
		switch self {
		case .normal: "Ícone do aplicativo com pasta azul e fundo branco."
		case .normalDark: "Ícone do aplicativo com pasta azul e fundo preto."
		case .alternative: "Ícone do aplicativo com pasta branca e fundo azul."
		case .alternativeDark: "Ícone do aplicativo com pasta branca e fundo preto."
		}
	}

	init(appIcon: String?) {
		self = Self.allCases.first { $0.appIcon == appIcon } ?? .normal
	}
}
