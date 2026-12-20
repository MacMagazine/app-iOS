@testable import MacMagazineUILibrary
import Testing

@Suite("ImageLoadRecovery Tests")
struct ImageLoadRecoveryTests {

    @Test("Should start without failure and without a pending reload")
    func initialState() {
        let recovery = ImageLoadRecovery()

        #expect(recovery.hasFailed == false)
        #expect(recovery.reloadToken == 0)
    }

    @Test("Should reload a failed image when the app becomes active")
    func reloadsAfterFailure() {
        var recovery = ImageLoadRecovery()

        recovery.recordFailure()
        recovery.appDidBecomeActive()

        #expect(recovery.reloadToken == 1)
        #expect(recovery.hasFailed == false)
    }

    @Test("Should not reload when the app becomes active and nothing failed")
    func ignoresActivationWithoutFailure() {
        var recovery = ImageLoadRecovery()

        recovery.appDidBecomeActive()

        #expect(recovery.reloadToken == 0)
    }

    @Test("Should not reload an image that loaded after an earlier failure")
    func successClearsFailure() {
        var recovery = ImageLoadRecovery()

        recovery.recordFailure()
        recovery.recordSuccess()
        recovery.appDidBecomeActive()

        #expect(recovery.reloadToken == 0)
        #expect(recovery.hasFailed == false)
    }

    @Test("Should reload only once per failure")
    func reloadsOncePerFailure() {
        var recovery = ImageLoadRecovery()

        recovery.recordFailure()
        recovery.appDidBecomeActive()
        recovery.appDidBecomeActive()

        #expect(recovery.reloadToken == 1)
    }

    @Test("Should reload again when the retried image fails again")
    func reloadsAgainAfterSecondFailure() {
        var recovery = ImageLoadRecovery()

        recovery.recordFailure()
        recovery.appDidBecomeActive()
        recovery.recordFailure()
        recovery.appDidBecomeActive()

        #expect(recovery.reloadToken == 2)
    }
}
