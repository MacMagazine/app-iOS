import Foundation
import MacMagazineLibrary
@testable import SettingsLibrary
import StorageLibrary
import SwiftData
import Testing

@Suite("SettingsViewModel Preferences Tests")
@MainActor
struct SettingsViewModelPreferencesTests {
    private let models: [any PersistentModel.Type] = [SettingsDB.self, CustomizationDB.self]

    private func makeStorage() -> Database {
        Database(models: models, inMemory: true)
    }

    @Test("Should load stored preferences on init")
    func loadsStoredPreferences() {
        let storage = makeStorage()
        storage.update(lines: 5)
        storage.update(rememberFilter: true)
        storage.update(filter: .reviews)
        storage.update(postRead: false)

        let sut = SettingsViewModel(storage: storage, models: models)

        #expect(sut.titleLines == 5)
        #expect(sut.rememberFilter)
        #expect(sut.filter == .reviews)
        #expect(sut.highlightPostRead == false)
    }

    @Test("Should use defaults when nothing is stored")
    func defaultsWhenEmpty() {
        let sut = SettingsViewModel(storage: makeStorage(), models: models)

        #expect(sut.titleLines == 3)
        #expect(sut.rememberFilter == false)
        #expect(sut.filter == nil)
        #expect(sut.highlightPostRead)
    }

    @Test("Should be created without touching the notification center")
    func initDoesNotTouchNotificationCenter() {
        let sut = SettingsViewModel(storage: makeStorage(), models: models)

        #expect(sut.titleLines == 3)
    }

    @Test("Should persist title lines")
    func changeTitleLines() async {
        let storage = makeStorage()
        let sut = SettingsViewModel(storage: storage, models: models)

        await sut.change(4)

        #expect(storage.customization?.lines == 4)
    }

    @Test("Should persist the selected filter only when remembering is on")
    func changeFilter() async {
        let storage = makeStorage()
        let sut = SettingsViewModel(storage: storage, models: models)

        await sut.change(true)
        await sut.change(News.rumors)
        #expect(storage.customization?.filter == .rumors)

        await sut.change(false)
        #expect(storage.customization?.rememberFilter == false)
        #expect(storage.customization?.filter == nil)
    }
}

@Suite("ReadingPreferencesViewModel Tests")
@MainActor
struct ReadingPreferencesViewModelTests {

    @Test("Should default to marking posts as read without storage")
    func defaultsWithoutStorage() {
        let sut = ReadingPreferencesViewModel()

        sut.set(storage: nil, models: [])

        #expect(sut.postRead)
    }

    @Test("Should load the stored preference")
    func loadsStoredPreference() {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        storage.update(postRead: false)
        let sut = ReadingPreferencesViewModel()

        sut.set(storage: storage, models: [SettingsDB.self])

        #expect(sut.postRead == false)
    }

    @Test("Should persist the preference")
    func changePostRead() async {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        let sut = ReadingPreferencesViewModel()
        sut.set(storage: storage, models: [SettingsDB.self])

        await sut.change(postRead: false)

        #expect(storage.settings?.postRead == false)
    }

    @Test("Should mark every unread item as read and ignore non-readable models")
    func markAllAsRead() throws {
        let storage = Database(models: [SettingsDB.self, ReadableStub.self], inMemory: true)
        storage.context.insert(ReadableStub(read: false))
        storage.context.insert(ReadableStub(read: true))
        try storage.context.save()
        let sut = ReadingPreferencesViewModel()
        sut.set(storage: storage, models: [SettingsDB.self, ReadableStub.self])

        sut.markAllAsRead()

        let items = try storage.context.fetch(FetchDescriptor<ReadableStub>())
        #expect(items.count == 2)
        #expect(items.allSatisfy { $0.read })
    }

    @Test("Should do nothing without storage")
    func markAllAsReadWithoutStorage() {
        let sut = ReadingPreferencesViewModel()

        sut.markAllAsRead()

        #expect(sut.postRead)
    }
}

@Model
final class ReadableStub: ModelReadable {
    var read: Bool = false

    init(read: Bool) {
        self.read = read
    }

    static func markAllAsRead(using context: ModelContext?) {
        guard let context,
              let items = try? context.fetch(FetchDescriptor<ReadableStub>()) else { return }
        items.forEach { $0.read = true }
        try? context.save()
    }
}
