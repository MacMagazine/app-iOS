import Foundation
@testable import PodcastLibrary
import Testing

@Suite("PlayerFormatting Tests")
struct PlayerFormattingTests {

    // MARK: - formatTime

    @Test("Should format minutes and seconds under one hour")
    func formatTimeUnderAnHour() {
        #expect(PlayerFormatting.formatTime(0) == "0:00")
        #expect(PlayerFormatting.formatTime(5) == "0:05")
        #expect(PlayerFormatting.formatTime(65) == "1:05")
        #expect(PlayerFormatting.formatTime(3_599) == "59:59")
    }

    @Test("Should include hours from one hour onwards")
    func formatTimeWithHours() {
        #expect(PlayerFormatting.formatTime(3_600) == "1:00:00")
        #expect(PlayerFormatting.formatTime(3_725) == "1:02:05")
        #expect(PlayerFormatting.formatTime(36_000) == "10:00:00")
    }

    @Test("Should show zero for non-finite times")
    func formatTimeNonFinite() {
        #expect(PlayerFormatting.formatTime(.nan) == "0:00")
        #expect(PlayerFormatting.formatTime(.infinity) == "0:00")
        #expect(PlayerFormatting.formatTime(-.infinity) == "0:00")
    }

    // MARK: - accessibleSpeedValue

    @Test("Should read normal speed as 'normal'")
    func accessibleNormalSpeed() {
        #expect(PlayerFormatting.accessibleSpeedValue(1.0) == "normal")
        #expect(PlayerFormatting.accessibleSpeedValue(1.0004) == "normal")
    }

    @Test("Should read other speeds in Portuguese with a comma decimal")
    func accessibleOtherSpeeds() {
        #expect(PlayerFormatting.accessibleSpeedValue(2.0) == "2 vezes")
        #expect(PlayerFormatting.accessibleSpeedValue(1.5) == "1,5 vezes")
        #expect(PlayerFormatting.accessibleSpeedValue(0.75) == "0,75 vezes")
    }

    // MARK: - formattedSpeedForButton

    @Test("Should append x only for the selected speed")
    func buttonSuffix() {
        #expect(PlayerFormatting.formattedSpeedForButton(2.0, isSelected: true) == "2x")
        #expect(PlayerFormatting.formattedSpeedForButton(2.0, isSelected: false) == "2")
    }

    @Test("Should keep one decimal digit for fractional speeds")
    func buttonFractionalSpeed() {
        let selected = PlayerFormatting.formattedSpeedForButton(1.5, isSelected: true)

        #expect(selected.hasPrefix("1"))
        #expect(selected.hasSuffix("5x"))
        #expect(selected.count == 4)
    }

    // MARK: - safeDuration

    @Test("Should pass through a valid duration")
    func safeDurationValid() {
        #expect(PlayerFormatting.safeDuration(120) == 120)
    }

    @Test("Should fall back to a tiny positive duration when unknown or invalid")
    func safeDurationFallback() {
        #expect(PlayerFormatting.safeDuration(0) == 0.1)
        #expect(PlayerFormatting.safeDuration(-5) == 0.1)
        #expect(PlayerFormatting.safeDuration(.nan) == 0.1)
        #expect(PlayerFormatting.safeDuration(.infinity) == 0.1)
    }

    // MARK: - displayTime

    @Test("Should clamp the display time into 0...duration")
    func displayTimeClamping() {
        #expect(PlayerFormatting.displayTime(30, safeDuration: 100) == 30)
        #expect(PlayerFormatting.displayTime(-10, safeDuration: 100) == 0)
        #expect(PlayerFormatting.displayTime(500, safeDuration: 100) == 100)
    }

    @Test("Should show zero for non-finite display times")
    func displayTimeNonFinite() {
        #expect(PlayerFormatting.displayTime(.nan, safeDuration: 100) == 0)
        #expect(PlayerFormatting.displayTime(.infinity, safeDuration: 100) == 0)
    }

    // MARK: - episodeDate

    @Test("Should omit the year for episodes from the current year")
    func episodeDateInCurrentYear() throws {
        let calendar = try utcCalendar()
        let date = try day(2026, 7, 31, calendar: calendar)
        let now = try day(2026, 12, 22, calendar: calendar)

        #expect(PlayerFormatting.episodeDate(date, now: now, calendar: calendar) == "31 de julho")
    }

    @Test("Should include the year for episodes from other years")
    func episodeDateFromAnotherYear() throws {
        let calendar = try utcCalendar()
        let date = try day(2025, 12, 31, calendar: calendar)
        let now = try day(2026, 1, 1, calendar: calendar)

        #expect(PlayerFormatting.episodeDate(date, now: now, calendar: calendar) == "31 de dezembro de 2025")
    }

    private func utcCalendar() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        return calendar
    }

    private func day(_ year: Int, _ month: Int, _ day: Int, calendar: Calendar) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
    }
}
