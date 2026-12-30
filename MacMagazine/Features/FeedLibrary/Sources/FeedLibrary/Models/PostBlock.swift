import Foundation

/// A piece of a post that can be read as text on its own, without images, embeds or boxes.
public enum PostBlock: Equatable, Sendable {
    case heading(AttributedString, level: Int)
    case paragraph(AttributedString)
    case quote(AttributedString)
    case listItem(AttributedString, marker: Marker, level: Int)
    case code(String)
    case note(AttributedString)
    case app(name: String, price: String)

    public enum Marker: Equatable, Sendable {
        case bullet
        case number(Int)
    }
}
