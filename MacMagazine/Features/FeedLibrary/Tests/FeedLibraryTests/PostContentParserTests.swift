@testable import FeedLibrary
import Foundation
import Testing

@Suite("PostContentParser Tests")
struct PostContentParserTests {

    // MARK: - Text

    @Test("Should keep bold, italic and code")
    func keepsFormatting() throws {
        let text = try #require(paragraph("Um <strong>iPhone</strong> <em>novo</em> com <kbd>⌘</kbd>"))

        #expect(String(text.characters) == "Um iPhone novo com ⌘")
        #expect(intent(of: "iPhone", in: text) == .stronglyEmphasized)
        #expect(intent(of: "novo", in: text) == .emphasized)
        #expect(intent(of: "⌘", in: text) == .code)
    }

    @Test(
        "Should join the pieces of a paragraph like a browser",
        arguments: [
            ("  Um\n   texto ", "Um texto"),
            ("Um<br />dois", "Um\ndois"),
            ("Q&#038;A &#8220;aqui&#8221; &amp; ali&nbsp;&mdash; fim", "Q&A “aqui” & ali\u{00A0}— fim"),
            ("AT&T; e R&D", "AT&T; e R&D"),
            ("<a href=\"https://example.com/?a>b\" download>Um link</a>", "Um link"),
            ("Telas OLED <sup class=\"modern-footnotes-footnote\">1</sup> novas", "Telas OLED novas"),
            ("Telas OLED <sup class=\"modern-footnotes-footnote\">1</sup>, novas", "Telas OLED, novas"),
            ("Use <kbd>⌘ command</kbd> <kbd>,</kbd>", "Use ⌘ command ,")
        ]
    )
    func joinsText(html: String, expected: String) throws {
        let text = try #require(paragraph(html))

        #expect(String(text.characters) == expected)
    }

    @Test("Should decode the excerpt")
    func decodesExcerpt() {
        #expect(PostContentParser.plainText(from: "Chegou finalmente,&#8230;") == "Chegou finalmente,…")
    }

    // MARK: - Blocks

    @Test("Should number the items of a list, even when it continues another one")
    func numbersLists() {
        let html = """
        <ol class="wp-block-list"><li>Um</li></ol>
        <ol start="2" class="wp-block-list"><li>Dois<ul class="wp-block-list"><li>Dentro</li></ul></li><li>Três</li></ol>
        """

        #expect(PostContentParser.blocks(from: html) == [
            .listItem("Um", marker: .number(1), level: 0),
            .listItem("Dois", marker: .number(2), level: 0),
            .listItem("Dentro", marker: .bullet, level: 1),
            .listItem("Três", marker: .number(3), level: 0)
        ])
    }

    @Test("Should keep quotes, code and credits apart from the text")
    func keepsOtherBlocks() {
        let html = """
        <blockquote class="wp-block-quote"><p class="wp-block-paragraph">Citação</p></blockquote>
        <pre class="wp-block-code"><code>brew install jq
          --quiet</code></pre>
        <p class="wp-block-paragraph"><span class="credito">via <a href="#">MacRumors</a></span></p>
        """

        #expect(PostContentParser.blocks(from: html) == [
            .quote("Citação"),
            .code("brew install jq\n  --quiet"),
            .note("via MacRumors")
        ])
    }

    @Test(
        "Should leave out what isn't text, including blocks it doesn't know",
        arguments: [
            "<div class=\"wp-block-group posts-relacionados\"><p class=\"wp-block-paragraph\">Posts relacionados</p></div>",
            "<figure class=\"wp-block-image\"><img src=\"a.jpg\" alt><figcaption>Legenda</figcaption></figure>",
            "<figure class=\"wp-block-embed\"><blockquote class=\"twitter-tweet\"><p>Tweet</p></blockquote></figure>",
            "<div class=\"mm-amz\"><div class=\"mm-amz__title\">iPhone</div></div>",
            "<h3 class=\"modern-footnotes-list-heading\">Notas de rodapé</h3><div>1 Nota</div>",
            "<p><strong><a href=\"https://apps.apple.com/br/app/id1\">App</a></strong>, de Alguém<br />Grátis · Baixar</p>",
            "<section class=\"bloco-do-futuro\"><p class=\"wp-block-paragraph\">Novidade</p></section>",
            "<p class=\"wp-block-paragraph ocultar-no-watch\">Só no site</p>",
            "<p class=\"wp-block-paragraph notaTransparencia\">NOTA DE TRANSPARÊNCIA</p>",
            "<p class=\"wp-block-paragraph notaDoFuturo\">Outro aviso</p>",
            "<script>if (a < b) { document.write('<p class=\"wp-block-paragraph\">x</p>') }</script>",
            "<!-- <p class=\"wp-block-paragraph\">Comentário</p> -->"
        ]
    )
    func leavesOutOtherBlocks(html: String) {
        let text = "<p class=\"wp-block-paragraph\">Texto</p>"

        #expect(PostContentParser.blocks(from: text + html + text) == [.paragraph("Texto"), .paragraph("Texto")])
    }

    @Test("Should keep paragraphs that only have a different style")
    func keepsStyledParagraphs() {
        let html = "<p class=\"wp-block-paragraph has-text-align-center has-drop-cap\">Texto</p>"

        #expect(PostContentParser.blocks(from: html) == [.paragraph("Texto")])
    }

    @Test("Should show the apps in posts about apps on sale")
    func showsAppsOnSale() {
        let html = """
        <p><strong><a href="https://apps.apple.com/br/app/id1">Jogo</a></strong>, de Alguém<br />\
        R$ 6,90 (antes, R$ 29,90) · <a href="https://apps.apple.com/br/app/id1">Baixar na App Store</a></p>
        <p class="wp-block-paragraph">Puzzles.</p>
        """

        #expect(PostContentParser.blocks(from: html) == [
            .app(name: "Jogo", price: "R$ 6,90 (antes, R$ 29,90)"),
            .paragraph("Puzzles.")
        ])
    }

    @Test("Should list the titles of posts picked by the editors")
    func listsPickedPosts() {
        let html = """
        <div class="cnvs-block-posts"><article><h2 class="cs-entry__title"><a href="#">Um post</a></h2>\
        <div class="cs-meta-author">Autor</div></article></div>
        """

        #expect(PostContentParser.blocks(from: html) == [.listItem("Um post", marker: .bullet, level: 0)])
    }

    @Test("Should drop headings left without content")
    func dropsEmptySections() {
        let html = """
        <h2 class="wp-block-heading">Vídeo</h2><figure class="wp-block-embed"></figure>
        <h2 class="wp-block-heading">Texto</h2><h3 class="wp-block-heading">Detalhe</h3>
        <p class="wp-block-paragraph">Aqui</p>
        <h2 class="wp-block-heading">Galeria</h2><h3 class="wp-block-heading">Fotos</h3>
        """

        #expect(PostContentParser.blocks(from: html) == [
            .heading("Texto", level: 2),
            .heading("Detalhe", level: 3),
            .paragraph("Aqui")
        ])
    }

    @Test("Should survive broken or missing HTML", arguments: ["", "<", "<p", "</p></div>", "texto solto", "<!--", "&"])
    func survivesBrokenHTML(html: String) {
        #expect(PostContentParser.blocks(from: html).isEmpty)
    }
}

// MARK: - Helpers

private extension PostContentParserTests {
    func paragraph(_ html: String) -> AttributedString? {
        let blocks = PostContentParser.blocks(from: "<p class=\"wp-block-paragraph\">\(html)</p>")
        guard case let .paragraph(text) = blocks.first else { return nil }
        return text
    }

    func intent(of piece: String, in text: AttributedString) -> InlinePresentationIntent? {
        text.range(of: piece).flatMap { text[$0].inlinePresentationIntent }
    }
}
