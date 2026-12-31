import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("Date.toWidgetDisplay Tests")
struct DateExtensionsTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .current
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        let components = DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)
        return calendar.date(from: components) ?? .distantPast
    }

    @Test("Posts from today show 'Hoje' and the time")
    func today() {
        let text = date(19, 13, 30).toWidgetDisplay(relativeTo: date(19, 17, 0), calendar: calendar)

        #expect(text == "Hoje, 13:30")
    }

    @Test("Posts from the previous day show 'Ontem' and the time")
    func yesterday() {
        let text = date(18, 18, 5).toWidgetDisplay(relativeTo: date(19, 9, 0), calendar: calendar)

        #expect(text == "Ontem, 18:05")
    }

    @Test("Older posts show day, month and time")
    func older() {
        let text = date(15, 8, 0).toWidgetDisplay(relativeTo: date(19, 9, 0), calendar: calendar)

        #expect(text == "15/12, 08:00")
    }

    @Test("Overnight gap keeps the text correct", arguments: [(19, 23, 59), (20, 0, 1)])
    func midnightBoundary(day: Int, hour: Int, minute: Int) {
        let text = date(19, 18, 0).toWidgetDisplay(relativeTo: date(day, hour, minute), calendar: calendar)

        #expect(text == (day == 19 ? "Hoje, 18:00" : "Ontem, 18:00"))
    }
}

@Suite("Date.toTimeAgoDisplay Tests")
struct TimeAgoDisplayTests {
    @Test("Old posts show the date, with the time when asked", arguments: [(true, "15/01/2026 08:05"), (false, "15/01/2026")])
    func absolute(showTime: Bool, expected: String) throws {
        let date = try Date("2026-01-15T11:05:00Z", strategy: .iso8601)

        #expect(date.toAbsoluteDisplay(showTime: showTime) == expected)
    }

    @Test("The date is the one of the newsroom, even when it is already the next day in London")
    func newsroomTimeZone() throws {
        let date = try Date("2026-01-16T01:30:00Z", strategy: .iso8601)

        #expect(date.toAbsoluteDisplay(showTime: true) == "15/01/2026 22:30")
    }

    @Test("Posts older than a week show the date instead of the elapsed time")
    func olderThanAWeek() {
        let date = Date(timeIntervalSinceNow: -9 * 86_400)

        #expect(date.toTimeAgoDisplay(showTime: true) == date.toAbsoluteDisplay(showTime: true))
        #expect(date.toTimeAgoDisplay(showTime: false) == date.toAbsoluteDisplay(showTime: false))
    }

    @Test("Recent posts show the elapsed time")
    func recent() {
        let text = Date(timeIntervalSinceNow: -2 * 3_600 - 60).toTimeAgoDisplay(showTime: true)

        #expect(text == "há 2 horas")
    }
}
