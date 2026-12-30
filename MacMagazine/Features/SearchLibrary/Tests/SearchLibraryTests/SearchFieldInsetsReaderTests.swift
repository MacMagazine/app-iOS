@testable import SearchLibrary
import Testing
import UIKit

@Suite("SearchFieldInsetsReader Tests")
@MainActor
struct SearchFieldInsetsReaderTests {
    @Test("Content growing with its own margins does not change the measured insets")
    func insetsIgnoreContentWidth() throws {
        let screen = CGRect(x: 0, y: 0, width: 402, height: 874)
        let controller = UIViewController()
        controller.navigationItem.searchController = UISearchController()
        controller.navigationItem.preferredSearchBarPlacement = .stacked
        controller.navigationItem.hidesSearchBarWhenScrolling = false

        let window = UIWindow(frame: screen)
        window.rootViewController = UINavigationController(rootViewController: controller)
        window.isHidden = false
        window.layoutIfNeeded()

        var reported: [SearchFieldInsets] = []
        let view = SearchFieldInsetsReader.InsetsView(frame: screen)
        view.onChange = { reported.append($0) }
        controller.view.addSubview(view)
        view.layoutIfNeeded()
        let first = try #require(reported.last)

        view.frame = screen.insetBy(dx: -1.0 / 3, dy: 0)
        view.layoutIfNeeded()

        #expect(reported == [first])
    }
}
