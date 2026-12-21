import Foundation
@testable import MacMagazineUILibrary
import Testing

@Suite("DiskCacheTrimmer Tests")
struct DiskCacheTrimmerTests {

    private func makeDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func write(_ name: String, bytes: Int, daysAgo: Int, in directory: URL) throws {
        let url = directory.appending(path: name)
        try Data(count: bytes).write(to: url)
        let date = Date().addingTimeInterval(-Double(daysAgo) * 86_400)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
    }

    private func names(in directory: URL) throws -> Set<String> {
        Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
    }

    @Test("Should remove the oldest files until the folder fits the limit")
    func removesOldestFirst() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try write("old", bytes: 4_096, daysAgo: 10, in: directory)
        try write("middle", bytes: 4_096, daysAgo: 5, in: directory)
        try write("new", bytes: 4_096, daysAgo: 1, in: directory)

        DiskCacheTrimmer(directory: directory, limitInBytes: 9_000).trim()

        #expect(try names(in: directory) == ["middle", "new"])
    }

    @Test("Should keep everything when the folder is under the limit")
    func keepsFilesUnderLimit() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try write("a", bytes: 1_000, daysAgo: 3, in: directory)
        try write("b", bytes: 1_000, daysAgo: 2, in: directory)

        DiskCacheTrimmer(directory: directory, limitInBytes: 1_000_000).trim()

        #expect(try names(in: directory) == ["a", "b"])
    }

    @Test("Should also trim files inside subfolders")
    func trimsNestedFiles() throws {
        let directory = try makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let nested = directory.appending(path: "nested")
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try write("old", bytes: 8_192, daysAgo: 9, in: nested)
        try write("new", bytes: 8_192, daysAgo: 1, in: directory)

        DiskCacheTrimmer(directory: directory, limitInBytes: 9_000).trim()

        #expect(try names(in: nested).isEmpty)
        #expect(try names(in: directory).contains("new"))
    }

    @Test("Should do nothing when the folder does not exist")
    func ignoresMissingDirectory() {
        let missing = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

        DiskCacheTrimmer(directory: missing, limitInBytes: 1).trim()

        #expect(!FileManager.default.fileExists(atPath: missing.path))
    }
}
