import Foundation

/// Extracts what can be read as text from the HTML of a post.
///
/// Only the kinds of block known to be text are kept. Everything else (images, embeds, related
/// posts, product and app boxes, and any block the site starts using in the future) is left out,
/// so new blocks never leak into the text while the app isn't updated.
public enum PostContentParser {
    /// CSS class editors can add to any block, on the site, to leave it out of the text.
    static let hiddenClass = "ocultar-no-watch"

    private static let footnoteClass = "modern-footnotes-footnote"

    public static func blocks(from html: String) -> [PostBlock] {
        let elements = HTMLElement(name: "", children: HTMLTreeBuilder.nodes(from: html)).elements
        let isAppSale = elements.contains { appBox(from: $0)?.isOnSale == true }
        let blocks = elements.flatMap { element in
            guard isAppSale, let box = appBox(from: element) else { return blocks(from: element) }
            return [.app(name: box.name, price: box.price)]
        }
        return removingEmptySections(from: blocks)
    }

    /// Text without tags or encoded characters, such as the excerpt that comes in the feed.
    public static func plainText(from html: String) -> String {
        HTMLElement(name: "", children: HTMLTreeBuilder.nodes(from: html)).text
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Blocks

private extension PostContentParser {
    static func blocks(from element: HTMLElement) -> [PostBlock] {
        let classes = element.classes
        guard !classes.contains(hiddenClass) else { return [] }

        switch element.name {
        case "p" where isPlainParagraph(classes):
            return paragraph(from: element)

        case "h2", "h3", "h4", "h5", "h6":
            guard classes.contains("wp-block-heading"),
                  let level = element.name.last?.wholeNumberValue else { return [] }
            return text(from: element).map { [.heading($0, level: level)] } ?? []

        case "ul", "ol":
            guard classes.contains("wp-block-list") else { return [] }
            return listItems(from: element, level: 0)

        case "blockquote" where classes.contains("wp-block-quote"):
            return element.elements.compactMap { text(from: $0).map(PostBlock.quote) }

        case "pre" where classes.contains("wp-block-code"):
            let code = element.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return code.isEmpty ? [] : [.code(code)]

        case "div" where classes.contains("cnvs-block-posts"):
            return postTitles(in: element)

        default:
            return []
        }
    }

    /// Paragraphs with a class of their own are notices, such as the transparency note, and are left
    /// out. The `has-` classes only change how WordPress displays the text.
    static func isPlainParagraph(_ classes: Set<String>) -> Bool {
        classes.contains("wp-block-paragraph")
            && classes.allSatisfy { $0 == "wp-block-paragraph" || $0.hasPrefix("has-") }
    }

    static func paragraph(from element: HTMLElement) -> [PostBlock] {
        guard let text = text(from: element) else { return [] }

        let isCredit = element.elements.first?.classes.contains("credito") == true
        return [isCredit ? .note(text) : .paragraph(text)]
    }

    /// App Store boxes are left out, except in posts about apps on sale, where they are the
    /// content itself and the text around them makes no sense alone.
    static func appBox(from element: HTMLElement) -> AppBox? {
        guard element.name == "p", element.classes.isEmpty,
              let title = element.elements.first,
              title.elements.first?.attributes["href"]?.contains("apps.apple.com") == true,
              let lines = text(from: element).map({ String($0.characters).split(separator: "\n") }),
              lines.count > 1,
              let price = lines[1].components(separatedBy: " · ").first else { return nil }
        return AppBox(name: title.text, price: price)
    }

    /// Posts picked by the editors, as in the weekly list of most read articles.
    static func postTitles(in element: HTMLElement) -> [PostBlock] {
        guard !element.classes.contains("cs-entry__title") else {
            return text(from: element).map { [.listItem($0, marker: .bullet, level: 0)] } ?? []
        }
        return element.elements.flatMap(postTitles(in:))
    }

    static func listItems(from list: HTMLElement, level: Int) -> [PostBlock] {
        var number = list.attributes["start"].flatMap(Int.init) ?? 1
        var items = [PostBlock]()

        for item in list.elements where item.name == "li" && !item.classes.contains(hiddenClass) {
            if let text = text(from: item) {
                items.append(.listItem(text, marker: list.name == "ol" ? .number(number) : .bullet, level: level))
                number += 1
            }
            for nested in item.elements where nested.name == "ul" || nested.name == "ol" {
                items += listItems(from: nested, level: level + 1)
            }
        }
        return items
    }

    /// Drops headings left with nothing to introduce once the other blocks are gone.
    static func removingEmptySections(from blocks: [PostBlock]) -> [PostBlock] {
        var result = [PostBlock]()
        for block in blocks.reversed() {
            if case let .heading(_, level) = block {
                switch result.last {
                case .none, .note:
                    continue
                case let .heading(_, nextLevel) where nextLevel <= level:
                    continue
                default:
                    break
                }
            }
            result.append(block)
        }
        return result.reversed()
    }
}

// MARK: - Text

private extension PostContentParser {
    static func text(from element: HTMLElement) -> AttributedString? {
        var builder = InlineTextBuilder()
        append(element.children, to: &builder, intent: [])
        return builder.text
    }

    static func append(_ nodes: [HTMLNode], to builder: inout InlineTextBuilder, intent: InlinePresentationIntent) {
        for node in nodes {
            switch node {
            case let .text(text):
                builder.append(text, intent: intent)
            case let .element(element):
                append(element, to: &builder, intent: intent)
            }
        }
    }

    static func append(_ element: HTMLElement, to builder: inout InlineTextBuilder, intent: InlinePresentationIntent) {
        let classes = element.classes
        guard !classes.contains(hiddenClass) else { return }
        guard !classes.contains(footnoteClass) else {
            builder.skipFootnote()
            return
        }

        switch element.name {
        case "br":
            builder.appendLineBreak()
        case "strong", "b":
            append(element.children, to: &builder, intent: intent.union(.stronglyEmphasized))
        case "em", "i", "cite":
            append(element.children, to: &builder, intent: intent.union(.emphasized))
        case "s", "del":
            append(element.children, to: &builder, intent: intent.union(.strikethrough))
        case "code", "kbd":
            append(element.children, to: &builder, intent: intent.union(.code))
        case "a", "span", "u", "ins", "mark", "small", "sub", "sup", "time", "abbr", "q", "p":
            append(element.children, to: &builder, intent: intent)
        default:
            break
        }
    }
}

private struct AppBox {
    let name: String
    let price: String

    var isOnSale: Bool { price.contains("(antes") }
}

/// Joins the pieces of a paragraph the way a browser does, collapsing the spaces between them.
private struct InlineTextBuilder {
    private var result = AttributedString()
    private var lastCharacter: Character?
    private var followsFootnote = false

    var text: AttributedString? {
        var trimmed = result
        while let last = trimmed.characters.last, last.isWhitespace {
            trimmed.characters.removeLast()
        }
        return trimmed.characters.isEmpty ? nil : trimmed
    }

    mutating func append(_ text: String, intent: InlinePresentationIntent) {
        if followsFootnote {
            followsFootnote = false
            if lastCharacter == " ", text.first?.isPunctuation == true {
                result.characters.removeLast()
                lastCharacter = result.characters.last
            }
        }

        var collapsed = ""
        for character in text {
            let isSpace = character.isWhitespace && character != "\u{00A0}"
            let previous = collapsed.last ?? lastCharacter
            if isSpace {
                guard let previous, !previous.isWhitespace else { continue }
                collapsed.append(" ")
            } else {
                collapsed.append(character)
            }
        }
        guard !collapsed.isEmpty else { return }

        var piece = AttributedString(collapsed)
        if !intent.isEmpty {
            piece.inlinePresentationIntent = intent
        }
        result += piece
        lastCharacter = collapsed.last
    }

    mutating func appendLineBreak() {
        guard lastCharacter != nil else { return }
        if lastCharacter == " " {
            result.characters.removeLast()
        }
        result += AttributedString("\n")
        lastCharacter = "\n"
    }

    /// Footnotes come after a space that is only wanted when a word follows them.
    mutating func skipFootnote() {
        followsFootnote = true
    }
}
