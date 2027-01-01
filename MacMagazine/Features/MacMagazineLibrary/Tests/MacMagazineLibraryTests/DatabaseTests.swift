import CoreData
import Foundation
@testable import MacMagazineLibrary
import SwiftData
import Testing

@Model
final class Note {
    var text = ""
    var isPinned = false

    init(text: String, isPinned: Bool = false) {
        self.text = text
        self.isPinned = isPinned
    }
}

@Suite("Database Tests")
@MainActor
struct DatabaseTests {
    private let sut = Database(models: [Note.self], inMemory: true)

    @Test("Should fetch with a filter and an order")
    func fetch() {
        ["b", "a", "c"].forEach { sut.context.insert(Note(text: $0, isPinned: $0 != "c")) }

        let pinned = sut.fetch(Note.self, predicate: #Predicate { $0.isPinned }, sortBy: [SortDescriptor(\.text)])

        #expect(pinned.map(\.text) == ["a", "b"])
        #expect(sut.fetch(Note.self).count == 3)
    }

    @Test("Should use one context for the screens and for the saves")
    func singleContext() {
        #expect(sut.context === sut.sharedModelContainer.mainContext)
        #expect(sut.context.autosaveEnabled)
    }

    @Test("Databases in memory should not share records nor use iCloud")
    func inMemory() {
        sut.context.insert(Note(text: "a"))
        let other = Database(models: [Note.self], inMemory: true)
        let configuration = Database.configuration(for: Schema([Note.self]), appGroupID: "group.any", inMemory: true)

        #expect(other.fetch(Note.self).isEmpty)
        #expect(configuration.isStoredInMemoryOnly)
        #expect(configuration.cloudKitContainerIdentifier == nil)
    }

    @Test("The store should keep its name, which is how the favorites are found after an update")
    func storeName() {
        let configuration = Database.configuration(for: Schema([Note.self]), appGroupID: nil, inMemory: false)

        #expect(configuration.url.lastPathComponent == "default.store")
        #expect(!configuration.isStoredInMemoryOnly)
    }

    @Test("Only an import that ended well should count as new records from iCloud")
    func cloudEvents() {
        #expect(CloudEvent(type: .import, endDate: .now, succeeded: true, error: nil).isFinishedImport)
        #expect(!CloudEvent(type: .import, endDate: nil, succeeded: false, error: nil).isFinishedImport)
        #expect(!CloudEvent(type: .export, endDate: .now, succeeded: true, error: nil).isFinishedImport)

        let failure = CloudEvent(type: .import, endDate: .now, succeeded: false, error: URLError(.timedOut))
        #expect(!failure.isFinishedImport)
        #expect(failure.error != nil)
        #expect(CloudEvent(Notification(name: NSPersistentCloudKitContainer.eventChangedNotification)) == nil)
    }
}
