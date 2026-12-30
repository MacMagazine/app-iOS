import Foundation
@testable import MacMagazineUILibrary
import Testing

@Suite("WebCacheCleanupSchedule Tests")
@MainActor
struct WebCacheCleanupScheduleTests {

    private func makeDefaults() -> UserDefaults {
        let name = "WebCacheCleanupScheduleTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func run(_ sut: WebCacheCleanupSchedule, at date: Date) async -> Int {
        var cleared = 0
        await sut.runIfNeeded(now: date) { cleared += 1 }
        return cleared
    }

    @Test("First run should only start the clock without clearing anything")
    func firstRunDoesNotClear() async {
        let sut = WebCacheCleanupSchedule(defaults: makeDefaults())

        #expect(await run(sut, at: Date()) == 0)
    }

    @Test("Should not clear before the interval has passed")
    func doesNotClearEarly() async {
        let sut = WebCacheCleanupSchedule(defaults: makeDefaults())
        let start = Date()
        _ = await run(sut, at: start)

        #expect(await run(sut, at: start.addingTimeInterval(6 * 86_400)) == 0)
    }

    @Test("Should clear once the interval has passed and restart the clock")
    func clearsAfterInterval() async {
        let sut = WebCacheCleanupSchedule(defaults: makeDefaults())
        let start = Date()
        _ = await run(sut, at: start)
        let afterWeek = start.addingTimeInterval(8 * 86_400)

        #expect(await run(sut, at: afterWeek) == 1)
        #expect(await run(sut, at: afterWeek.addingTimeInterval(86_400)) == 0)
    }
}
