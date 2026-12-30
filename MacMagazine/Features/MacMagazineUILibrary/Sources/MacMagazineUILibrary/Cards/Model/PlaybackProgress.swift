import Foundation

/// How much of a video or podcast episode was already played.
public struct PlaybackProgress: Equatable, Sendable {
    private enum Limit {
        static let finishedSeconds = 10.0
        static let finishedShare = 0.1
        static let roundingSeconds = 5.0
    }

    /// Played share, from 0 to 1. It is 1 as soon as only the last few seconds are left.
    public let fraction: Double

    public var isFinished: Bool { fraction >= 1 }

    /// Returns `nil` when nothing was played or the duration cannot be trusted.
    ///
    /// - Parameters:
    ///   - current: Saved position, in seconds.
    ///   - duration: Formatted duration, such as "04:13" or "01:02:30".
    public init?(current: Double, duration: String) {
        let total = Self.seconds(in: duration)
        guard current.isFinite, current > 0, total > 0 else { return nil }

        // Exact hours reach the app without their zeros ("01:30" for 1h00m30s), so a position
        // beyond the end means a wrong duration, not a finished video.
        guard current <= total + Limit.roundingSeconds else { return nil }

        fraction = Self.isEnding(at: current, of: total) ? 1 : current / total
    }
}

public extension PlaybackProgress {
    /// Whether only the last few seconds are left. Both values are in seconds.
    static func isEnding(at current: Double, of total: Double) -> Bool {
        current >= total - min(Limit.finishedSeconds, total * Limit.finishedShare)
    }

    /// Length in seconds of a formatted duration, or `nil` when it cannot be trusted.
    static func length(of duration: String) -> Double? {
        let total = seconds(in: duration)
        return total > 0 ? total : nil
    }
}

private extension PlaybackProgress {
    static func seconds(in duration: String) -> Double {
        let components = duration.split(separator: ":").map { Double($0) }
        return components.reduce(0) { total, component in
            guard let component else { return .nan }
            return total * 60 + component
        }
    }
}
