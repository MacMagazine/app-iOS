import Foundation

enum HTMLNode: Equatable {
    case text(String)
    case element(HTMLElement)
}

struct HTMLElement: Equatable {
    let name: String
    var attributes: [String: String] = [:]
    var children: [HTMLNode] = []

    var classes: Set<String> {
        Set((attributes["class"] ?? "").split(whereSeparator: \.isWhitespace).map(String.init))
    }

    var elements: [HTMLElement] {
        children.compactMap {
            guard case let .element(element) = $0 else { return nil }
            return element
        }
    }

    var text: String {
        children.map {
            switch $0 {
            case let .text(text): text
            case let .element(element): element.text
            }
        }
        .joined()
    }
}

/// Reads the HTML of a post into a tree of elements.
///
/// Foundation's `XMLParser` stops at the first attribute without a value or unclosed `<br>`, both
/// common in posts, and watchOS has no WebKit.
struct HTMLTreeBuilder {
    private static let voidElements: Set<String> = [
        "area", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"
    ]
    private static let rawTextElements: Set<String> = ["script", "style"]

    private var openElements = [HTMLElement(name: "")]

    static func nodes(from html: String) -> [HTMLNode] {
        var builder = HTMLTreeBuilder()
        return builder.build(from: html)
    }

    private mutating func build(from html: String) -> [HTMLNode] {
        var rest = html[...]

        while let tagStart = rest.firstIndex(of: "<") {
            append(text: rest[..<tagStart])
            rest = rest[tagStart...]

            if rest.hasPrefix("<!--") {
                rest = rest.range(of: "-->").map { rest[$0.upperBound...] } ?? ""
                continue
            }
            guard let tagEnd = Self.endOfTag(in: rest) else {
                rest = ""
                break
            }

            let tag = rest[rest.index(after: tagStart)..<tagEnd]
            rest = rest[rest.index(after: tagEnd)...]

            if tag.hasPrefix("/") {
                close(tag.dropFirst().trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
            } else if let name = open(tag), Self.rawTextElements.contains(name) {
                let closing = rest.range(of: "</\(name)", options: .caseInsensitive)
                rest = closing.map { rest[$0.lowerBound...] } ?? ""
            }
        }
        append(text: rest)

        while openElements.count > 1 {
            closeLast()
        }
        return openElements[0].children
    }
}

// MARK: - Tree

private extension HTMLTreeBuilder {
    mutating func append(text: Substring) {
        guard !text.isEmpty else { return }
        openElements[openElements.count - 1].children.append(.text(HTMLEntities.decode(text)))
    }

    mutating func open(_ tag: Substring) -> String? {
        guard let first = tag.first, first.isLetter else { return nil }

        let name = tag.prefix { !$0.isWhitespace && $0 != "/" }
        let element = HTMLElement(
            name: name.lowercased(),
            attributes: Self.attributes(in: tag[name.endIndex...])
        )

        if Self.voidElements.contains(element.name) {
            openElements[openElements.count - 1].children.append(.element(element))
        } else {
            openElements.append(element)
        }
        return element.name
    }

    mutating func close(_ name: String) {
        guard openElements.dropFirst().contains(where: { $0.name == name }) else { return }
        while let last = openElements.last {
            closeLast()
            if last.name == name { return }
        }
    }

    mutating func closeLast() {
        let element = openElements.removeLast()
        openElements[openElements.count - 1].children.append(.element(element))
    }
}

// MARK: - Tag

private extension HTMLTreeBuilder {
    static func endOfTag(in text: Substring) -> Substring.Index? {
        var quote: Character?
        for index in text.indices {
            let character = text[index]
            if let openQuote = quote {
                if character == openQuote { quote = nil }
            } else if character == "\"" || character == "'" {
                quote = character
            } else if character == ">" {
                return index
            }
        }
        return nil
    }

    static func attributes(in text: Substring) -> [String: String] {
        var attributes = [String: String]()
        var rest = text

        while true {
            rest = rest.drop { $0.isWhitespace || $0 == "/" || $0 == "=" }
            guard !rest.isEmpty else { return attributes }

            let name = rest.prefix { !$0.isWhitespace && $0 != "=" && $0 != "/" }
            rest = rest[name.endIndex...].drop(while: \.isWhitespace)

            var value = ""[...]
            if rest.first == "=" {
                rest = rest.dropFirst().drop(while: \.isWhitespace)
                if let quote = rest.first, quote == "\"" || quote == "'" {
                    value = rest.dropFirst().prefix { $0 != quote }
                    rest = rest[value.endIndex...].dropFirst()
                } else {
                    value = rest.prefix { !$0.isWhitespace }
                    rest = rest[value.endIndex...]
                }
            }
            attributes[name.lowercased()] = HTMLEntities.decode(value)
        }
    }
}

// MARK: - Entities

enum HTMLEntities {
    private static let named: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{00A0}",
        "hellip": "…", "mdash": "—", "ndash": "–", "bull": "•", "middot": "·",
        "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "laquo": "«", "raquo": "»",
        "copy": "©", "reg": "®", "trade": "™", "deg": "°", "times": "×", "euro": "€"
    ]
    private static let maximumLength = 10

    static func decode(_ text: some StringProtocol) -> String {
        var result = ""
        var rest = text[...]

        while let start = rest.firstIndex(of: "&") {
            result += rest[..<start]
            rest = rest[start...]

            let candidate = rest.dropFirst().prefix(maximumLength)
            if let end = candidate.firstIndex(of: ";"),
               let character = character(for: String(candidate[..<end])) {
                result += character
                rest = rest[rest.index(after: end)...]
            } else {
                result += "&"
                rest = rest.dropFirst()
            }
        }
        return result + rest
    }

    private static func character(for entity: String) -> String? {
        guard entity.hasPrefix("#") else { return named[entity] }

        let number = entity.dropFirst()
        let code = number.first?.lowercased() == "x" ? UInt32(number.dropFirst(), radix: 16) : UInt32(number)
        return code.flatMap(Unicode.Scalar.init).map { String(Character($0)) }
    }
}
