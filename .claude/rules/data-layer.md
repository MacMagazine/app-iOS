# Data Layer — SwiftData, search, podcast, multi-platform

## SwiftData models

All models use the `DB` suffix. Schema registered in `MainViewModel.init()`.

| Model | Package | Purpose |
|-------|---------|---------|
| `FeedDB` | FeedLibrary | News articles (postId, title, pubDate, categories, favorite) |
| `PodcastDB` | FeedLibrary | Podcast episodes (podcastURL, duration, current playback position) |
| `VideoDB` | VideosLibrary | What the user did with a video (favorite, playback position), plus a copy of its data |
| `SettingsDB` | SettingsLibrary | User preferences, subscription state |
| `CustomizationDB` | SettingsLibrary | Tab/feature customization |
| `RecentSearchDB` | SearchLibrary | Recent search queries (max 20) |

**Model protocols:**
- `ModelFavoritable` — delete non-favorites cleanup
- `ModelDuplicable` — iCloud deduplication on sync

`Database` (MacMagazineLibrary) opens the store and has one context, the one of the screens. Never change the App Group
(`group.com.brit.macmagazine.data`), the file name (`default.store`) or the name of a model: the app would open an empty
store and people would lose their favorites. New properties need a default value. `imports()` tells when records arrive
from iCloud. Before changing a model, install the App Store version in a simulator, mark favorites, and update over it.

**A new model or property also has to reach iCloud before the app goes to TestFlight.** Builds made by Xcode use the
Development environment, which accepts new fields by itself; TestFlight and the App Store use Production, which refuses
the whole batch and stops the sync ("Cannot create or modify field … in production schema"). In the CloudKit Console,
container `iCloud.com.brit.macmagazine.cloudkit`, use Deploy Schema Changes. Fields can't be removed from Production.
A sync test only counts between two TestFlight builds.

## Data sources

- **HTTP** — `HTTPClient` and `Endpoint` (MacMagazineLibrary). Tests pass their own `HTTPClient { url in … }`
- **WordPress RSS/XML** — News articles, podcasts (via `FeedLibrary/FeedService`)
- **Video catalog** — Every video of the channel, in one JSON file published by the website
  (`/feed/?mm-videos=1`). `VideoCatalog` keeps it in memory and on disk; it is never stored in SwiftData
- **SwiftData** — Local persistence with iCloud sync
- **UserDefaults** — Small values: push preference and token (shared with the notification extension), MM Live event

## Search system (SearchLibrary)

### Two-phase search

1. **Local (instant)** — SwiftData queries against `FeedDB` and `PodcastDB`, and titles of the whole
   `VideoCatalog` (the 20 newest matches among other results, all of them in the videos filter)
2. **Remote (async)** — WordPress API via `FeedViewModel.searchAll()` returns mixed results

### NLP pipeline (Apple NaturalLanguage framework)

```
User query → Tokenizer (Portuguese) → Lemmatizer → Entity Extraction
           → QueryIntent (normalizedTerms, entities, categories, contentTypes)
```

### Key types

| Type | Purpose |
|------|---------|
| `SearchViewModel` | Orchestrator: debounce, phases, recent searches |
| `QueryProcessor` | NLP: tokenize, lemmatize, entity extraction |
| `QueryIntent` | Parsed intent: terms, categories, content types |
| `LocalSearchService` | SwiftData queries for news and podcasts |
| `VideoSearchService` | Title search in the video catalog |
| `RemoteFeedSearchService` | WordPress API, classifies results by category |
| `SearchResultMerger` | Deduplication, merge and sorting |
| `RelevanceScorer` | Title/excerpt/category/recency scoring |
| `PortugueseLexicon` | Portuguese keyword mappings, stop words |

### Result classification (remote)

WordPress search returns mixed posts — always classify, never assume all results are news:
- `podcastURL` non-empty → `.podcast` (with full `PodcastDB` data)
- Otherwise → `.news`, including posts of the site's video category (`NewsCategoryMMTV`): they are
  articles. `.video` is only for videos of the catalog (`Video`)

Results of the website keep its order (Relevanssi, best match first), given by `SearchResult.websiteRank`. In
"Tudo", one video goes after every three of them, and what exists only on the device goes last. The website receives
the query as it was typed.

Until the website answers, or without connection, results are sorted by `RelevanceScorer`, with ties broken by pubDate, newest first. Queries with
a recency word ("recente", "último"…) are sorted by pubDate only.

## Video system (VideosLibrary)

| Type | Purpose |
|------|---------|
| `Video` | A video of the catalog (value type) |
| `VideoCatalog` (`@Observable`) | Loads, refreshes and searches the catalog |
| `SavedVideos` | Reads and writes `VideoDB` records, created only when a video is played or favorited |
| `VideoPlayer` (`@Observable`) | The only player of the app: opening, closing, saved position |
| `YouTubePage` | Page with YouTube's IFrame API, kept in the root view by `.videoPlayer(_:)` |
| `AdaptiveVideoCard` | Card that opens its video |

The entity and attribute names of `VideoDB` can't change: favorites saved since version 5 depend on them.

## Podcast system (PodcastLibrary)

### PodcastPlayerManager (`@MainActor @Observable`)

Global audio playback state injected via `@Environment`. Available everywhere. Manages:
- AVPlayer lifecycle, audio session, remote transport controls
- Chapter parsing from audio metadata
- Play position tracking (`currentTime`, `duration`)
- Mini player ↔ full player transitions

### Card views

| View | Layout | When |
|------|--------|------|
| `AdaptivePodcastCardView` | Smart dispatcher | Always used |
| `GlassPodcastCardView` | Glass overlay + play button | Primary (normal text) |
| `PodcastCardView` | Image top + metadata below | Accessibility (large text) |

### Mini player

`PodcastMiniPlayerModifier` applies at the tab level:
- iPhone: `tabViewBottomAccessory` mini player
- iPad: `safeAreaInset` floating player
- Full player sheet available from all contexts (search, news, podcasts)

## Subscription (SettingsLibrary)

| Type | Purpose |
|------|---------|
| `SubscriptionService` | Protocol for the App Store; tests pass their own |
| `AppStoreSubscriptionService` | StoreKit 2: products, purchases, renewals and refunds |
| `SubscriptionViewModel` | State of the Settings section; saves the expiry date in `SettingsDB` |

The saved date is the one the App Store gives: end of the period, end of the grace period, or refund. An account
that never had a subscription leaves it alone, because it can come from another device through iCloud.

## Multi-platform

- **watchOS (`WatchApp/`)** — Minimal feed reader: `FeedMainViewModel` fetches news via `FeedLibrary` in pages of 20, stored with their HTML in `FeedDB.fullContent`. `PostContentParser` turns it into `PostBlock`s, keeping only the blocks known to be text; editors can hide any other block with the `ocultar-no-watch` CSS class. Paragraphs with a class of their own (notices) are left out too. `FavoritesSync` keeps the favorites equal to the iPhone's through WatchConnectivity (the latest change to each post wins; read status is never sent), and the post on screen, open or in the list, is offered to the iPhone by Handoff (`ReadingActivity`).
- **iOS Widget (`Widget/`)** — Timeline provider fetches latest posts (15 s deadline), downloads only the thumbnails the family shows in parallel (10 s timeout each) and downscales them with `WidgetImageDownscaler`, renders with `WidgetView`. Refreshes every 30 min (15 min after a failed or empty fetch, via `WidgetRefreshSchedule`) and falls back to the last good posts cached per family (`WidgetPostsCache`, Caches directory). Gallery previews use that cache only while it is under 5 min old; otherwise they fetch (4 s deadline), because families that aren't installed never get timeline reloads. Live Activities via `MacMagazineWidgetLiveActivity`.
- **watchOS Widget (`WatchWidget/`)** — Separate widget extension.
- **Widget data model** — `WidgetData` (postId, title, thumbnail, pubDate, link).
- macOS and visionOS via `#if os()` where needed. Primary targets: iOS and watchOS.

## External dependencies

### Firebase (`https://github.com/firebase/firebase-ios-sdk`)

Usage reports, only through `MacMagazineAnalytics`, a second product of the `MacMagazineLibrary` package. The app and the
features import it; widgets, the notification extension and the watch must not, so that Firebase stays out of them.
`AnalyticsEvent` holds the names and parameters the reports depend on: don't rename them. Tests pass their own
`AnalyticsService`.

### Kingfisher (`https://github.com/onevcat/Kingfisher.git`)

Remote images and their cache, through `RetryingAsyncImage`. Declared by `MacMagazineUILibrary`, `VideosLibrary` and,
in the Xcode project, the `WatchApp` target.
