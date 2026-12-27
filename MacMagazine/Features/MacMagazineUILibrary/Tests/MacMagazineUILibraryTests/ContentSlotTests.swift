import Foundation
@testable import MacMagazineUILibrary
import Testing

@Suite("Content slot Tests")
struct ContentSlotTests {
    private let list = UUID()
    private let post = UUID()

    @Test("Slot should start empty")
    func empty() {
        #expect(ContentSlot<String>().current == nil)
    }

    @Test("The view shown last should win, and the previous one should be back when it leaves")
    func latestWins() {
        var slot = ContentSlot<String>()
        slot.set("list", for: list)
        slot.set("post", for: post)
        #expect(slot.current == "post")

        slot.set(nil, for: post)
        #expect(slot.current == "list")
    }

    @Test("A view leaving after its replacement appeared should not clear the replacement")
    func lateRemoval() {
        var slot = ContentSlot<String>()
        slot.set("list", for: list)
        slot.set("post", for: post)
        slot.set(nil, for: list)
        #expect(slot.current == "post")
    }

    @Test("Updating a view should not move it ahead of the one on top")
    func update() {
        var slot = ContentSlot<String>()
        slot.set("list", for: list)
        slot.set("post", for: post)
        slot.set("updated list", for: list)
        #expect(slot.current == "post")

        slot.set(nil, for: post)
        #expect(slot.current == "updated list")
    }
}
