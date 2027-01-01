import FeedLibrary
import MacMagazineLibrary
import SwiftData
import SwiftUI
import WatchKit

@main
struct WatchApp: App {

    private let database: Database
    private let favoritesSync: FavoritesSync
    @State private var viewModel: FeedMainViewModel

    @WKApplicationDelegateAdaptor(WatchNotificationsDelegate.self)
    private var pushDelegate

    init() {
        let database = Database(models: [FeedDB.self], inMemory: false)
        self.database = database
        favoritesSync = FavoritesSync(storage: database)
        let feedMainViewModel = FeedMainViewModel(
            feedViewModel: FeedViewModel(storage: database)
        )
        _viewModel = State(wrappedValue: feedMainViewModel)
        favoritesSync.start()
    }

    var body: some Scene {
        WindowGroup {
            FeedMainView(viewModel: viewModel)
                .modelContainer(database.sharedModelContainer)
                .onAppear {
                    pushDelegate.viewModel = viewModel
                }
        }
    }
}
