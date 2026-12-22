import Foundation

enum PlayerFormatting {
    static func formatTime(_ time: TimeInterval) -> String {
        guard time.isFinite, !time.isNaN else { return "0:00" }

        let hours = Int(time) / 3600
        let minutes = Int(time) / 60 % 60
        let seconds = Int(time) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    /// "31 de julho", with the year only when the episode is not from the current one.
    static func episodeDate(
        _ date: Date,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> String {
        let isCurrentYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = isCurrentYear ? "d 'de' MMMM" : "d 'de' MMMM 'de' yyyy"
        return formatter.string(from: date)
    }

    static func accessibleSpeedValue(_ speed: Double) -> String {
        if abs(speed - 1.0) < 0.001 {
            return "normal"
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "pt-BR")
        formatter.minimumFractionDigits = speed.truncatingRemainder(dividingBy: 1) == 0.0 ? 0 : 1
        formatter.maximumFractionDigits = 2
        let base = formatter.string(from: NSNumber(value: speed)) ?? String(speed)
        return "\(base) vezes"
    }

    static func formattedSpeedForButton(_ value: Double, isSelected: Bool) -> String {
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.minimumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0.0 ? 0 : 1
        formatter.maximumFractionDigits = 1

        let base = formatter.string(from: NSNumber(value: value)) ?? String(value)
        return base + (isSelected ? "x" : "")
    }

    /// Slider upper bound; a tiny positive value keeps the range valid while the duration is unknown.
    static func safeDuration(_ rawDuration: Double) -> Double {
        guard rawDuration.isFinite,
              !rawDuration.isNaN,
              rawDuration > 0 else {
            return 0.1
        }
        return rawDuration
    }

    static func displayTime(_ time: TimeInterval, safeDuration: Double) -> TimeInterval {
        guard time.isFinite, !time.isNaN else { return 0 }
        return min(max(0, time), safeDuration)
    }
}
