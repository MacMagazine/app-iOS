import MacMagazineLibrary
@testable import SettingsLibrary
import StorageLibrary
import Testing

@Suite("PushOptionsViewModel Tests")
@MainActor
struct PushOptionsViewModelTests {
    private func makeSUT(
        status: PushPermissionStatus,
        stored: PushPreference? = nil
    ) -> PushOptionsViewModel {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        if let stored {
            storage.update(notification: stored.rawValue)
        }
        let sut = PushOptionsViewModel(authorizationStatus: { status })
        sut.storage = storage
        return sut
    }

    @Test("Defaults to none when permission is denied and nothing is stored")
    func deniedWithoutStoredPreferenceShowsNone() async {
        let sut = makeSUT(status: .denied)

        await sut.get()

        #expect(sut.isDenied)
        #expect(sut.type == .none)
    }

    @Test("Shows none when permission is denied even if a preference was stored")
    func deniedOverridesStoredPreference() async {
        let sut = makeSUT(status: .denied, stored: .featured)

        await sut.get()

        #expect(sut.type == .none)
    }

    @Test("Defaults to all when permission is not denied and nothing is stored")
    func authorizedWithoutStoredPreferenceShowsAll() async {
        let sut = makeSUT(status: .authorized)

        await sut.get()

        #expect(!sut.isDenied)
        #expect(sut.type == .all)
    }

    @Test("Keeps the stored preference when permission is authorized")
    func authorizedKeepsStoredPreference() async {
        let sut = makeSUT(status: .authorized, stored: .featured)

        await sut.get()

        #expect(sut.type == .featured)
    }
}
