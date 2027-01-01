import Foundation

public extension Date {
    /// Absolute date text for widgets, whose content cannot refresh between timeline reloads.
    ///
    /// Returns "Hoje, 13:30", "Ontem, 18:05" or "15/12, 08:00".
    func toWidgetDisplay(relativeTo reference: Date = Date(), calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "pt_BR")

        formatter.dateFormat = "HH:mm"
        let time = formatter.string(from: self)

        if calendar.isDate(self, inSameDayAs: reference) {
            return "Hoje, \(time)"
        }
        if calendar.isDate(self, inSameDayAs: calendar.date(byAdding: .day, value: -1, to: reference) ?? reference) {
            return "Ontem, \(time)"
        }

        formatter.dateFormat = "dd/MM"
        return "\(formatter.string(from: self)), \(time)"
    }

    func toTimeAgoDisplay(showTime: Bool) -> String {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: self, to: Date())

        guard let days = components.day, days <= 7 else {
            return toAbsoluteDisplay(showTime: showTime)
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}

extension Date {
    /// "15/12/2026" or "15/12/2026 08:00", always in the time of the newsroom, the one shown on the site.
    func toAbsoluteDisplay(showTime: Bool) -> String {
        let formatter = showTime ? DisplayFormatters.dateAndTime : DisplayFormatters.date
        return formatter.string(from: self)
    }
}

/// Date formatters are slow to create, and every card that comes into view needs one.
private enum DisplayFormatters {
    static let dateAndTime = absolute("dd/MM/yyyy HH:mm")
    static let date = absolute("dd/MM/yyyy")

    private static func absolute(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.timeZone = TimeZone(identifier: "America/Sao_Paulo")
        formatter.dateFormat = format
        return formatter
    }
}
