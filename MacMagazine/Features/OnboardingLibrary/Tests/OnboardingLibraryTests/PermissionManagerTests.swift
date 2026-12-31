import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary
@testable import OnboardingLibrary
import Testing

@Suite("PermissionManager Tests")
@MainActor
struct PermissionManagerTests {

    private func makeSUT() -> PermissionManager {
        PermissionManager(analytics: AnalyticsManager(), pushNotification: PushNotification())
    }

    // MARK: - Push section

    @Test("Should start with undetermined statuses")
    func initialStatuses() {
        let sut = makeSUT()

        #expect(sut.currentPushStatus == .notDetermined)
        #expect(sut.currentATTStatus == .notDetermined)
    }

    @Test("Should show the push section unless already authorized")
    func shouldShowPushSection() {
        let sut = makeSUT()

        sut.currentPushStatus = .notDetermined
        #expect(sut.shouldShowPushSection)

        sut.currentPushStatus = .denied
        #expect(sut.shouldShowPushSection)

        sut.currentPushStatus = .authorized
        #expect(!sut.shouldShowPushSection)
    }

    @Test("Should explain how to re-enable notifications after a denial")
    func pushTextWhenDenied() {
        let sut = makeSUT()

        sut.currentPushStatus = .denied

        #expect(sut.pushSectionText.contains("You previously denied notifications"))
    }

    @Test("Should use the default push text for every other status")
    func pushTextDefault() {
        let sut = makeSUT()

        for status in [PushPermissionStatus.notDetermined, .authorized] {
            sut.currentPushStatus = status
            #expect(!sut.pushSectionText.contains("previously denied"), "status \(status)")
            #expect(sut.pushSectionText.contains("iCloud"))
        }
    }

    @Test("Should leave the push status untouched when skipping")
    func skipPushKeepsStatus() {
        let sut = makeSUT()

        sut.skipPushPermission()

        #expect(sut.currentPushStatus == .notDetermined)
    }

    // MARK: - ATT section

    @Test("Should show the ATT section only while undetermined")
    func shouldShowATTSection() {
        let sut = makeSUT()

        sut.currentATTStatus = .notDetermined
        #expect(sut.shouldShowATTSection)

        for status in [ATTPermissionStatus.authorized, .denied, .restricted] {
            sut.currentATTStatus = status
            #expect(!sut.shouldShowATTSection, "status \(status)")
        }
    }

    @Test("Should provide a non-empty ATT explanation")
    func attText() {
        #expect(makeSUT().attSectionText.contains("privacy"))
    }
}
