import CoreGraphics
@testable import PodcastLibrary
import Testing

@Suite("ExpandingPlayerLayout Tests")
struct ExpandingPlayerLayoutTests {
    @Test("Player should be centered at its own size in a large window")
    func largeWindow() {
        let frame = ExpandingPlayerLayout.expandedFrame(in: CGSize(width: 2000, height: 1400))
        #expect(frame == CGRect(x: 690, y: 350, width: 620, height: 700))
    }

    @Test("Player should shrink to keep a margin in a small window")
    func smallWindow() {
        let frame = ExpandingPlayerLayout.expandedFrame(in: CGSize(width: 500, height: 600))
        #expect(frame == CGRect(x: 20, y: 20, width: 460, height: 560))
    }

    @Test("Size should never be empty or negative while the window has no size yet")
    func emptyWindow() {
        let frame = ExpandingPlayerLayout.expandedFrame(in: .zero)
        #expect(frame.width > 0 && frame.height > 0)
    }
}
