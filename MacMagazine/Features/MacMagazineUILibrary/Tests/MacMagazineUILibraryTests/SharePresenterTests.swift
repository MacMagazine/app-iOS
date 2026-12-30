@testable import MacMagazineUILibrary
import Testing
import UIKit

@Suite("SharePresenter Tests")
@MainActor
struct SharePresenterTests {
    private final class StubController: UIViewController {
        private let stubbedPresented: UIViewController?

        init(presented: UIViewController? = nil) {
            stubbedPresented = presented
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            nil
        }

        override var presentedViewController: UIViewController? {
            stubbedPresented
        }
    }

    @Test("Returns nil when there is no root view controller")
    func noRoot() {
        #expect(SharePresenter.topViewController(from: nil) == nil)
    }

    @Test("Returns the root when nothing is presented")
    func rootOnly() {
        let root = StubController()
        #expect(SharePresenter.topViewController(from: root) === root)
    }

    @Test("Follows the presented chain to the top-most controller")
    func presentedChain() {
        let top = StubController()
        let root = StubController(presented: StubController(presented: top))
        #expect(SharePresenter.topViewController(from: root) === top)
    }
}
