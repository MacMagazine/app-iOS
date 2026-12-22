import Foundation

extension String {
    /// Reads "1:00:37" as "1 hora e 37 segundos". Digits are kept so VoiceOver inflects them ("uma hora").
    var spokenDuration: String {
        let segments = split(separator: ":", omittingEmptySubsequences: false).map { Int($0) }
        let values = segments.compactMap { $0 }
        guard (1...3).contains(segments.count), values.count == segments.count else { return self }

        let padded = Array(repeating: 0, count: 3 - values.count) + values
        let components = DateComponents(hour: padded[0], minute: padded[1], second: padded[2])

        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "pt_BR")
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.zeroFormattingBehavior = .dropAll
        return formatter.string(from: components) ?? self
    }
}
