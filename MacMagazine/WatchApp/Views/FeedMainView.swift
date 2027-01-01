import FeedLibrary
import MacMagazineLibrary
import SwiftData
import SwiftUI
import WatchKit

private struct HandoffState: Equatable {
    let postId: String?
    let isActive: Bool
}

struct FeedMainView: View {

    // MARK: - SwiftData

    @Environment(\.modelContext) private var modelContext

    @Query private var items: [FeedDB]

    @Environment(\.scenePhase) private var scenePhase

    // MARK: - State

    @State private var viewModel: FeedMainViewModel

    init(viewModel: FeedMainViewModel) {
        _viewModel = State(wrappedValue: viewModel)
        _items = Query(sort: \FeedDB.pubDate, order: .reverse)
    }

    /// Posts without gaps between them, leaving out old favorites that are still stored.
    private var posts: [FeedDB] {
        guard let oldestLoadedDate = viewModel.oldestLoadedDate else {
            return Array(items.prefix(FeedPagePosition.postsPerPage))
        }
        return items.filter { $0.pubDate >= oldestLoadedDate }
    }

    /// Post offered to the iPhone by Handoff: the open one or, in the list, the one on screen.
    private var postForHandoff: FeedDB? {
        if let openPost = viewModel.selectedPostForDetail { return openPost }
        return posts.indices.contains(viewModel.selectedIndex) ? posts[viewModel.selectedIndex] : nil
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            rootContent
                .navigationDestination(item: $viewModel.selectedPostForDetail) { post in
                    FeedDetailView(
                        post: post,
                        favoriteAction: { viewModel.toggleFavorite(post, modelContext: modelContext) }
                    )
                }
                .onOpenURL { url in
                    guard url.scheme == "macmagazine", url.host == "news" else { return }

                    let parts = url.pathComponents.filter { $0 != "/" }
                    if parts.count >= 2, parts[0] == "post" {
                        let postId = parts[1]
                        viewModel.openPost(withId: postId, modelContext: modelContext)
                    }
                }
        }
        .task(id: HandoffState(postId: postForHandoff?.postId, isActive: scenePhase == .active)) {
            guard scenePhase == .active else { return }
            await viewModel.offerHandoff(of: postForHandoff)
        }
        .task {
            await viewModel.refresh(modelContext: modelContext)
        }
        .onChange(of: scenePhase) {
            guard scenePhase == .active else { return }
            Task {
                await viewModel.refreshOnReturn(modelContext: modelContext)
            }
        }
        .onChange(of: viewModel.pendingPushLink) {
            guard viewModel.pendingPushLink != nil else { return }
            Task {
                await viewModel.refresh(modelContext: modelContext)
            }
        }
    }

    // MARK: - Root Content

    @ViewBuilder
    private var rootContent: some View {
        if !posts.isEmpty {
            carouselRowScreen(items: posts)
        } else if viewModel.isRefreshing {
            loadingScreen
        } else {
            switch viewModel.status {
            case .idle, .loading:
                loadingScreen

            case let .error(reason):
                errorScreen(reason: reason)

            case .done:
                emptyScreen
            }
        }
    }

    // MARK: - Navigation Title

    @ViewBuilder
    private func navigationTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption)
            .frame(alignment: .trailing)
            .multilineTextAlignment(.trailing)
            .lineLimit(2)
    }

    // MARK: - Loading

    private var loadingScreen: some View {
        VStack {
            ProgressView()
            Text("Carregando…")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .navigationTitle { navigationTitle("MacMagazine") }
    }

    // MARK: - Error / Empty Screens

    private func errorScreen(reason: String) -> some View {
        statusScreen(
            imageSystemName: "exclamationmark.triangle.fill",
            title: "Algo deu errado",
            message: reason,
            buttonTitle: "Tentar novamente",
            buttonAction: {
                Task {
                    await viewModel.refresh(modelContext: modelContext)
                }
            }
        )
    }

    private var emptyScreen: some View {
        statusScreen(
            imageSystemName: "tray.fill",
            title: "Sem itens",
            message: "Toque abaixo para tentar carregar novamente.",
            buttonTitle: "Atualizar",
            buttonAction: {
                Task {
                    await viewModel.refresh(modelContext: modelContext)
                }
            }
        )
    }

    private func statusScreen(
        imageSystemName: String,
        title: String,
        message: String,
        buttonTitle: String,
        buttonAction: @escaping () -> Void
    ) -> some View {
        ZStack {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: imageSystemName)
                    .font(.system(size: 28, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)

                Text(title)
                    .font(.headline)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .safeAreaInset(edge: .bottom) {
            Spacer()
            Button(buttonTitle, action: buttonAction)
                .buttonStyle(.glass)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 20)
        }
        .padding(.top, 8)
        .ignoresSafeArea()
    }

    // MARK: - Full Screen Carousel

    private func carouselRowScreen(items: [FeedDB]) -> some View {
        GeometryReader { geometry in
            let size = geometry.size

            ZStack(alignment: .trailing) {
                ScrollViewReader { proxy in
                    List {
                        ForEach(Array(items.enumerated()), id: \.element.postId) { index, post in
                            row(post: post, size: size)
                                .id(index)
                        }

                        loadMoreRow
                    }
                    .listStyle(.carousel)
                    .scrollIndicators(.hidden)
                    .onPullToRefresh(lastTouch: { viewModel.lastTouch }, perform: refresh)
                    .onPreferenceChange(FeedScrollPositionKey.self) { positions in
                        let newIndex = viewModel.computeSelectedIndexByMidY(items: items, positions: positions)
                        if newIndex != viewModel.selectedIndex {
                            viewModel.selectedIndex = newIndex
                        }
                    }
                    .onScrollPhaseChange { _, phase in
                        guard phase == .idle, !isShowingLoadMoreButton(total: items.count) else { return }
                        withAnimation {
                            proxy.scrollTo(viewModel.selectedIndex, anchor: .center)
                        }
                    }
                    .onChange(of: viewModel.scrollToTopCount) {
                        proxy.scrollTo(0, anchor: .top)
                    }
                }

                FeedDotsIndicatorView(
                    position: FeedPagePosition(index: viewModel.selectedIndex, total: items.count)
                )
                .frame(maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 4)
            }
            .onChange(of: viewModel.selectedIndex) {
                Task {
                    await viewModel.loadMoreIfNeeded(index: viewModel.selectedIndex, total: items.count)
                }
            }
            .sheet(item: $viewModel.postForActions) { post in
                PostActionsView(
                    post: post,
                    favoriteAction: { viewModel.toggleFavorite(post, modelContext: modelContext) }
                )
            }
        }
        .ignoresSafeArea()
        .toolbar {
            if viewModel.isRefreshing {
                ToolbarItem(placement: .topBarLeading) {
                    ProgressView()
                        .accessibilityLabel("Atualizando posts")
                }
            }
        }
    }

    private func row(post: FeedDB, size: CGSize) -> some View {
        FeedRowView(post: post)
            .frame(width: size.width, height: size.height)
            .reportFeedRowPosition(postId: post.postId)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .onTapGesture {
                guard viewModel.postForActions == nil else { return }
                viewModel.selectedPostForDetail = post
            }
            .onPressAndHold {
                viewModel.postForActions = post
            } onTouch: {
                viewModel.lastTouch = .now
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(post.title), \(post.dateText)")
            .accessibilityValue(post.favorite ? "Favoritado" : "")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                viewModel.selectedPostForDetail = post
            }
            .accessibilityAction(named: post.favorite ? "Desfavoritar" : "Favoritar") {
                viewModel.toggleFavorite(post, modelContext: modelContext)
            }
            .accessibilityAction(named: "Mais ações") {
                viewModel.postForActions = post
            }
            .accessibilityActions {
                if post.postId == posts.first?.postId {
                    Button("Atualizar posts", action: refresh)
                }
            }
    }

    private func refresh() {
        Task {
            await viewModel.refresh(modelContext: modelContext, minimumDuration: .seconds(1))
        }
    }

    private func isShowingLoadMoreButton(total: Int) -> Bool {
        viewModel.hasFailedLoadingMore && viewModel.selectedIndex == total - 1
    }

    @ViewBuilder
    private var loadMoreRow: some View {
        if viewModel.isLoadingMore {
            ProgressView()
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .accessibilityLabel("Carregando mais posts")
        } else if viewModel.hasFailedLoadingMore {
            Button("Carregar mais") {
                Task {
                    await viewModel.loadMore()
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Preview Support

#if DEBUG
extension FeedMainViewModel {
    static func preview(status: FeedViewModel.Status) -> FeedMainViewModel {
        let database = Database(models: [FeedDB.self], inMemory: true)
        let feedVM = FeedViewModel(storage: database)
        let viewModel = FeedMainViewModel(feedViewModel: feedVM)

        viewModel.setStatusForPreview(status)

        return viewModel
    }
}

struct FeedPreviewHost: View {
    let container: ModelContainer
    let viewModel: FeedMainViewModel

    init(
        status: FeedViewModel.Status,
        seedItems: Bool
    ) {
        let schema = Schema([FeedDB.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)

        do {
            let tmpContainer = try ModelContainer(for: schema, configurations: [config])

            if seedItems {
                for item in FeedDB.previewItems {
                    tmpContainer.mainContext.insert(item)
                }
                try tmpContainer.mainContext.save()
            }

            self.container = tmpContainer
            self.viewModel = .preview(status: status)
        } catch {
            fatalError("Failed to create preview container: \(error)")
        }
    }

    var body: some View {
        FeedMainView(viewModel: viewModel)
            .modelContainer(container)
    }
}

#Preview("Feed • Loading") {
    FeedPreviewHost(status: .loading, seedItems: false)
}

#Preview("Feed • Error") {
    FeedPreviewHost(status: .error(reason: "Sem conexão com a internet."), seedItems: false)
}

#Preview("Feed • Done (sem registros)") {
    FeedPreviewHost(status: .done, seedItems: false)
}

#Preview("Feed • Done (com registros)") {
    FeedPreviewHost(status: .done, seedItems: true)
}
#endif
