import Foundation
import MacMagazineLibrary
@testable import SettingsLibrary
import StorageLibrary
import Testing

@Suite("Database Customization Tests")
@MainActor
struct DatabaseCustomizationTests {

    @Test("Should create the customization record on first update", arguments: [2, 5])
    func updateLinesCreates(lines: Int) {
        let database = Database(models: [CustomizationDB.self], inMemory: true)

        database.update(lines: lines)

        #expect(database.customization?.lines == lines)
    }

    @Test("Should store the filter only when rememberFilter is on")
    func filterHonorsRememberFilter() {
        let database = Database(models: [CustomizationDB.self], inMemory: true)
        database.update(rememberFilter: true)

        database.update(filter: .reviews)
        #expect(database.customization?.filter == .reviews)

        database.update(rememberFilter: false)
        database.update(filter: .reviews)
        #expect(database.customization?.filter == nil)
    }

    @Test("Should not create a record when only the filter changes")
    func filterWithoutRecord() {
        let database = Database(models: [CustomizationDB.self], inMemory: true)

        database.update(filter: .reviews)

        #expect(database.customization == nil)
    }

    @Test("Should delete duplicate customization records")
    func duplicatesAreRemoved() {
        let database = Database(models: [CustomizationDB.self], inMemory: true)
        database.context.insert(CustomizationDB(lines: 1))
        database.context.insert(CustomizationDB(lines: 2))
        try? database.context.save()

        _ = database.customization

        #expect(database.fetch(CustomizationDB.self).count == 1)
    }
}
