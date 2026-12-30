import Foundation

/// The post being read on a device, offered by Handoff to the others.
public enum ReadingActivity {
    /// Also listed under `NSUserActivityTypes` in the Info.plist of the app that opens it.
    public static let type = "com.brit.macmagazine.reading"

    /// Handoff only accepts web addresses, and raises an exception for any other.
    public static func webpageURL(for link: String) -> URL? {
        guard let url = URL(string: link), ["http", "https"].contains(url.scheme?.lowercased()) else { return nil }
        return url
    }
}
