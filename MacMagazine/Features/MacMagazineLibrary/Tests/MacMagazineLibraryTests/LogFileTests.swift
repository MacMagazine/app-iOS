import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("LogFile Tests")
struct LogFileTests {

    private func makeDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func writeLog(lines: Int, in directory: URL) throws {
        let content = (1...lines)
            .map { "21/12/2026 14:30 ℹ️ [A.swift - f(): 1] evento \($0)" }
            .joined(separator: "\n") + "\n"
        try content.write(to: directory.appendingPathComponent(LogFile.name), atomically: true, encoding: .utf8)
    }

    @Test("Should read only the tail of a large log and skip the partial first line")
    func tailSkipsPartialLine() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try writeLog(lines: 200, in: directory)

        let result = LogFile.tail(in: directory, maxBytes: 500)

        #expect(result.contains("evento 200"))
        #expect(!result.contains("evento 1\n"))
        #expect(result.hasPrefix("21/12/2026"))
    }

    @Test("Should return the whole log when it is smaller than the limit")
    func tailOfSmallLog() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try writeLog(lines: 3, in: directory)

        let result = LogFile.tail(in: directory, maxBytes: 100_000)

        #expect(result.contains("evento 1\n"))
        #expect(result.contains("evento 3"))
    }

    @Test("Should return an empty string when the log does not exist")
    func missingLog() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

        #expect(LogFile.tail(in: directory).isEmpty)
    }

    @Test("Should trim a log that grew past the limit and keep the most recent lines")
    func trimsLargeLog() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try writeLog(lines: 500, in: directory)
        let url = directory.appendingPathComponent(LogFile.name)
        let before = try #require(try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)

        LogFile.trim(in: directory, maxBytes: 10_000, keeping: 2_000)

        let after = try #require(try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)
        let content = try String(contentsOf: url, encoding: .utf8)
        #expect(before > 10_000)
        #expect(after <= 2_000)
        #expect(content.hasPrefix("21/12/2026"))
        #expect(content.contains("evento 500"))
        #expect(!content.contains("evento 1\n"))
    }

    @Test("Should leave a log under the limit untouched")
    func keepsSmallLog() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try writeLog(lines: 10, in: directory)
        let url = directory.appendingPathComponent(LogFile.name)
        let before = try Data(contentsOf: url)

        LogFile.trim(in: directory, maxBytes: 100_000, keeping: 2_000)

        #expect(try Data(contentsOf: url) == before)
    }

    @Test("Should not fail when there is no log to trim")
    func trimsMissingLog() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

        LogFile.trim(in: directory)

        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }
}
