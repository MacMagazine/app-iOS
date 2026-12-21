import Foundation

/// Keeps a cache folder under a size limit by deleting its oldest files first.
public struct DiskCacheTrimmer: Sendable {
    let directory: URL
    let limitInBytes: Int64

    private struct Entry {
        let url: URL
        let size: Int64
        let modified: Date
    }

    public init(directory: URL, limitInBytes: Int64) {
        self.directory = directory
        self.limitInBytes = limitInBytes
    }

    public func trim() {
        let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .contentModificationDateKey]
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) else { return }

        var files: [Entry] = []
        for case let url as URL in enumerator {
            guard let values = try? url.resourceValues(forKeys: Set(keys)),
                  values.isRegularFile == true else { continue }
            files.append(Entry(
                url: url,
                size: Int64(values.totalFileAllocatedSize ?? 0),
                modified: values.contentModificationDate ?? .distantPast
            ))
        }

        var total = files.reduce(Int64(0)) { $0 + $1.size }
        guard total > limitInBytes else { return }

        for file in files.sorted(by: { $0.modified < $1.modified }) {
            guard total > limitInBytes else { break }
            if (try? FileManager.default.removeItem(at: file.url)) != nil {
                total -= file.size
            }
        }
    }
}
