import FeedLibrary
import SwiftUI

struct PostBlockView: View {
    let block: PostBlock

    var body: some View {
        switch block {
        case let .heading(text, _):
            Text(text)
                .font(.headline)
                .padding(.top, 6)
                .accessibilityAddTraits(.isHeader)

        case let .paragraph(text):
            Text(text)

        case let .quote(text):
            Text(text)
                .foregroundStyle(.secondary)
                .padding(.leading, 10)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(.tint)
                        .frame(width: 3)
                }

        case let .listItem(text, marker, level):
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(marker.text)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                Text(text)
            }
            .padding(.leading, CGFloat(level) * 10)
            .accessibilityElement(children: .combine)

        case let .code(code):
            Text(code)
                .font(.footnote.monospaced())
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary, in: .rect(cornerRadius: 8))

        case let .note(text):
            Text(text)
                .font(.caption2)
                .foregroundStyle(.secondary)

        case let .app(name, price):
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .bold()
                Text(price)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 4)
            .accessibilityElement(children: .combine)
        }
    }
}

private extension PostBlock.Marker {
    var text: String {
        switch self {
        case .bullet: "•"
        case let .number(number): "\(number)."
        }
    }
}

#if DEBUG
#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: 12) {
            PostBlockView(block: .heading("Subtítulo", level: 2))
            PostBlockView(block: .paragraph("Um parágrafo comum do post."))
            PostBlockView(block: .quote("Uma citação."))
            PostBlockView(block: .listItem("Primeiro passo", marker: .number(1), level: 0))
            PostBlockView(block: .listItem("Um item", marker: .bullet, level: 0))
            PostBlockView(block: .code("brew install jq"))
            PostBlockView(block: .app(name: "Labyrinth City", price: "R$ 6,90 (antes, R$ 29,90)"))
            PostBlockView(block: .note("via MacRumors"))
        }
    }
}
#endif
