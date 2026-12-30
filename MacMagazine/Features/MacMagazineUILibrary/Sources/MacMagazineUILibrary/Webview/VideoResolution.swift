/// The width, in pixels, of the best video YouTube may send. It still chooses less when the connection is slow.
enum VideoResolution: Int {
    case ultraHD = 3840
    case fullHD = 1920
    case standard = 854

    /// - Parameters:
    ///   - isExpensive: Whether data has a cost. iOS tells it from the cellular plan, so unlimited 5G may not.
    ///   - isConstrained: Whether the person turned on Low Data Mode.
    init(isExpensive: Bool, isConstrained: Bool) {
        self = if isConstrained {
            .standard
        } else if isExpensive {
            .fullHD
        } else {
            .ultraHD
        }
    }
}
