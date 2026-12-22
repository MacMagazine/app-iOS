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
        TimelineView(.animation) { timeline in
            GeometryReader { geometry in
                Text(text)
                    .font(.body)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(height: geometry.size.height)
                    .offset(x: (fadeWidth ?? 0) + calculateOffset(for: timeline.date))
                    .onAppear { update() }
                    .onChange(of: text) { _, _ in update() }
            }
            .clipped()
            .mask { edgeMask }
        }
    }
}

private extension Ticker {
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

    func update() {
        textWidth = text.size(withAttributes: [.font: UIFont.preferredFont(forTextStyle: .body)]).width
        startTime = .now
    }

    func calculateOffset(for date: Date) -> CGFloat {
        guard textWidth > 0 else { return 0 }
        let cycle = startPause + textWidth / speed
        let elapsed = date.timeIntervalSince(startTime).truncatingRemainder(dividingBy: cycle)
        return -max(0, elapsed - startPause) * speed
    }
}
