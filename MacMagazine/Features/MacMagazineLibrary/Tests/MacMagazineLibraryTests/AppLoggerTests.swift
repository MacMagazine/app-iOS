import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("AppLogger Tests")
struct AppLoggerTests {

    private func makeDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    @Test("An entry has the date, the level, the place and the message", arguments: [
        (AppLogger.Level.debug, "31/12/2026 14:30 💬 [NewsView.swift - load(): 42] olá"),
        (AppLogger.Level.error, "31/12/2026 14:30 ‼️ [NewsView.swift - load(): 42] olá")
    ])
    func entryFormat(level: AppLogger.Level, expected: String) throws {
        let date = try Date("2026-12-31T17:30:00Z", strategy: .iso8601)

        let entry = AppLogger.entry("olá",
                                    level: level,
                                    date: date,
                                    file: "NewsLibrary/NewsView.swift",
                                    function: "load()",
                                    line: 42)

        #expect(entry == expected)
    }

    @Test("Entries are added to the log in order, creating the file")
    func writesToTheLog() throws {
        let directory = makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let logger = AppLogger(category: "Tests", directory: directory)

        logger.debug("primeiro")
        logger.error(["chave": 1])

        let lines = LogFile.tail(in: directory).split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines.first?.contains("💬 [AppLoggerTests.swift - writesToTheLog(): ") == true)
        #expect(lines.first?.hasSuffix("] primeiro") == true)
        #expect(lines.last?.contains("‼️") == true)
        #expect(lines.last?.hasSuffix("[\"chave\": 1]") == true)
    }

    @Test("Entries written at the same time are all kept whole")
    func concurrentEntries() async {
        let directory = makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let logger = AppLogger(category: "Tests", directory: directory)
        let text = String(repeating: "a", count: 300)

        await withTaskGroup(of: Void.self) { group in
            for index in 0..<200 {
                group.addTask { logger.debug("\(index) \(text)") }
            }
        }

        let lines = LogFile.tail(in: directory).split(separator: "\n")
        #expect(lines.count == 200)
        #expect(lines.allSatisfy { $0.hasSuffix(" \(text)") })
    }

    @Test("Without a directory nothing fails")
    func missingDirectory() {
        AppLogger(category: "Tests", directory: nil).debug("sem arquivo")
    }

    @Test("Long messages are split for the Console app without losing text", arguments: [0, 1, 1000, 1001, 2500])
    func consoleParts(length: Int) {
        let message = String(repeating: "é", count: length)

        let parts = AppLogger.consoleParts(of: message)

        #expect(parts.joined() == message)
        #expect(parts.count == max(1, Int((Double(length) / 1000).rounded(.up))))
        #expect(parts.allSatisfy { $0.count <= AppLogger.consoleLimit })
    }
}
