import Foundation

extension UserDefaults {
    private static let mmLiveKey = "mmLive"

    func save(event: MMLive) {
        guard let data = try? JSONEncoder().encode(event) else { return }
        set(data, forKey: Self.mmLiveKey)
    }

    func savedEvent() -> MMLive? {
        data(forKey: Self.mmLiveKey).flatMap { try? JSONDecoder().decode(MMLive.self, from: $0) }
    }
}
