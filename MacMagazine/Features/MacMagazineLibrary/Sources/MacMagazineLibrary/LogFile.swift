import Foundation

/// Access to the app log written by `AppLogger` in the Documents directory.
///
/// The logger appends forever, so the file is trimmed at launch to keep only its most recent part.
public enum LogFile {
    public static let name = "log.txt"
    public static let maxBytes = 1_000_000
    public static let keptBytes = 400_000

    public static var directory: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    }

    /// Adds an entry at the end of the log, creating the file when needed.
    ///
    /// Entries come from any thread: in append mode the system keeps each one whole.
    static func append(_ entry: String, named name: String = name, in directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let path = directory.appendingPathComponent(name).path
        let descriptor = open(path, O_WRONLY | O_APPEND | O_CREAT, S_IRUSR | S_IWUSR | S_IRGRP | S_IROTH)
        guard descriptor >= 0 else { return }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        try? handle.write(contentsOf: Data((entry + "\n").utf8))
    }

    /// Returns the end of the log as text, never starting in the middle of a line.
    public static func tail(named name: String = name,
                            in directory: URL,
                            maxBytes: Int = maxBytes) -> String {
        guard let data = tailData(named: name, in: directory, maxBytes: maxBytes) else { return "" }
        return String(bytes: data, encoding: .utf8) ?? ""
    }

    /// Rewrites the log with only its most recent lines when it grew past `maxBytes`.
    public static func trim(named name: String = name,
                            in directory: URL,
                            maxBytes: Int = maxBytes,
                            keeping keptBytes: Int = keptBytes) {
        let url = directory.appendingPathComponent(name)
        guard let size = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int,
              size > maxBytes,
              let data = tailData(named: name, in: directory, maxBytes: keptBytes) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private static func tailData(named name: String, in directory: URL, maxBytes: Int) -> Data? {
        let url = directory.appendingPathComponent(name)
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }

        guard let size = try? handle.seekToEnd() else { return nil }
        let offset = size > UInt64(maxBytes) ? size - UInt64(maxBytes) : 0
        guard (try? handle.seek(toOffset: offset)) != nil,
              let data = try? handle.readToEnd() else { return nil }

        guard offset > 0 else { return data }
        guard let firstBreak = data.firstIndex(of: UInt8(ascii: "\n")) else { return Data() }
        return data[data.index(after: firstBreak)...]
    }
}
