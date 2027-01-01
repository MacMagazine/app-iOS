import CoreText
import Foundation
@testable import MacMagazineLibrary
import SwiftUI
import Testing

@Suite("ContentTitleFont Tests")
struct ContentTitleFontTests {

    private func bundledFont() throws -> CTFont {
        let url = try #require(Bundle.module.url(forResource: ContentTitleFont.name, withExtension: "ttf"))
        let descriptors = try #require(CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor])
        return CTFontCreateWithFontDescriptor(try #require(descriptors.first), 100, nil)
    }

    @Test("Should bundle the font under the name the app asks for")
    func bundledName() throws {
        #expect(CTFontCopyPostScriptName(try bundledFont()) as String == ContentTitleFont.name)
    }

    @Test("Should have every letter used in Portuguese")
    func portugueseLetters() throws {
        let font = try bundledFont()
        let characters = Array("áàâãéêíóôõúüçñÁÀÂÃÉÊÍÓÔÕÚÜÇÑ“”‘’–—…€%&ºª".utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)

        #expect(CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count))
    }

    @Test("Should have capitals as tall as those of the system font", arguments: [
        (Font.TextStyle.title2, 22.0), (.title3, 20), (.headline, 17), (.body, 17), (.callout, 16), (.subheadline, 15)
    ])
    func matchesSystemHeight(style: Font.TextStyle, systemSize: CGFloat) throws {
        let system = try #require(CTFontCreateUIFontForLanguage(.system, systemSize, nil))
        let ratio = CTFontGetCapHeight(try bundledFont()) / 100
        let height = ratio * ContentTitleFont.size(for: style)

        #expect(abs(height - CTFontGetCapHeight(system)) < 0.5)
    }
}
