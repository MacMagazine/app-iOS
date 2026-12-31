import Foundation
import os

/// Log of the app, for the Console app and for `LogFile`, which goes with the problem reports.
public struct AppLogger: Sendable {
    enum Level: String {
        case debug = "💬"
        case error = "‼️"
    }

    /// The system cuts longer messages in the Console app.
    static let consoleLimit = 1000

    private let console: Logger
    private let directory: URL?

    public init(category: String) {
        self.init(category: category, directory: LogFile.directory)
    }

    init(category: String, directory: URL?) {
        self.console = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: category)
        self.directory = directory
    }

    public func debug(_ value: Any, file: String = #fileID, function: String = #function, line: UInt = #line) {
        let message = String(describing: value)
        for part in Self.consoleParts(of: message) {
            console.debug("\(part, privacy: .public)")
        }
        save(message, level: .debug, file: file, function: function, line: line)
    }

    public func error(_ value: Any, file: String = #fileID, function: String = #function, line: UInt = #line) {
        let message = String(describing: value)
        for part in Self.consoleParts(of: message) {
            console.error("\(part, privacy: .public)")
        }
        save(message, level: .error, file: file, function: function, line: line)
    }
}

extension AppLogger {
    static func consoleParts(of message: String) -> [String] {
        var parts: [String] = []
        var rest = Substring(message)
        repeat {
            parts.append(String(rest.prefix(consoleLimit)))
            rest = rest.dropFirst(consoleLimit)
        } while !rest.isEmpty
        return parts
    }

    /// The problem report finds the entries by the date at their start, so this format has to stay as it is.
    static func entry(
        _ message: String,
        level: Level,
        date: Date = .now,
        file: String,
        function: String,
        line: UInt
    ) -> String {
        let fileName = (file as NSString).lastPathComponent
        return "\(date.toAbsoluteDisplay(showTime: true)) \(level.rawValue) [\(fileName) - \(function): \(line)] \(message)"
    }

    private func save(_ message: String, level: Level, file: String, function: String, line: UInt) {
        guard let directory else { return }
        LogFile.append(Self.entry(message, level: level, file: file, function: function, line: line), in: directory)
    }
}
