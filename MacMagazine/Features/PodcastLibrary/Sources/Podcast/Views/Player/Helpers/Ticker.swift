import MacMagazineLibrary
import SwiftUI

struct Ticker: View {
    let text: String
    let speed: Double
    /// Fixed fade at both edges; the text rests just past it. `nil` fades 5% of the width.
    var fadeWidth: CGFloat?
    var startPause: TimeInterval = 0

    @State private var textWidth: CGFloat = 0
    @State private var startTime: Date = .now

    var body: some View {
        // Takes the height of one line at the current text size, so that large letters are never cut.
        Text(verbatim: " ")
            .font(.contentTitle(.body))
            .frame(maxWidth: .infinity)
            .overlay { scrollingText }
    }
}

private extension Ticker {
    var scrollingText: some View {
        TimelineView(.animation) { timeline in
            GeometryReader { geometry in
                Text(text)
                    .font(.contentTitle(.body))
                    .lineLimit(1)
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { update(width: $0) }
                    .frame(height: geometry.size.height)
                    .offset(x: (fadeWidth ?? 0) + calculateOffset(for: timeline.date))
                    .onChange(of: text) { _, _ in startTime = .now }
            }
            .clipped()
            .mask { edgeMask }
        }
    }

    @ViewBuilder
    var edgeMask: some View {
        if let fadeWidth {
            HStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                    .frame(width: fadeWidth)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: fadeWidth)
            }
        } else {
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.05),
                    .init(color: .black, location: 0.95),
                    .init(color: .clear, location: 1)
                ]),
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }

    func update(width: CGFloat) {
        textWidth = width
        startTime = .now
    }

    func calculateOffset(for date: Date) -> CGFloat {
        guard textWidth > 0 else { return 0 }
        let cycle = startPause + textWidth / speed
        let elapsed = date.timeIntervalSince(startTime).truncatingRemainder(dividingBy: cycle)
        return -max(0, elapsed - startPause) * speed
    }
}
