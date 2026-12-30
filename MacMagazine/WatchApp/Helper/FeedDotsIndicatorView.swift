import FeedLibrary
import SwiftUI

// MARK: - Dots Indicator

public struct FeedDotsIndicatorView: View {
    let position: FeedPagePosition

    public var body: some View {
        VStack(spacing: 5) {
            dots

            if position.page > 1 {
                Text(position.page, format: .number)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .padding(6)
        .glassEffect(.clear)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var dots: some View {
        ForEach(0..<position.dotCount, id: \.self) { index in
            Circle()
                .fill(dotColor(for: index))
                .frame(width: dotSize(for: index), height: dotSize(for: index))
                .shadow(color: index == position.dotIndex ? .white.opacity(0.5) : .clear, radius: 2)
                .animation(.easeInOut(duration: 0.2), value: position)
        }
    }

    private func dotColor(for index: Int) -> Color {
        index == position.dotIndex ? .white : .white.opacity(0.4)
    }

    private func dotSize(for index: Int) -> CGFloat {
        index == position.dotIndex ? 8 : 5
    }
}

#if DEBUG
#Preview {
    ZStack {
        Color.gray
        FeedDotsIndicatorView(position: FeedPagePosition(index: 13, total: 40))
    }
}
#endif
