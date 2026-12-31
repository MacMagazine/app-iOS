# Data Layer — SwiftData, search, podcast, multi-platform

## SwiftData models

All models use the `DB` suffix. Schema registered in `MainViewModel.init()`.

| Model | Package | Purpose |
|-------|---------|---------|
| `FeedDB` | FeedLibrary | News articles (postId, title, pubDate, categories, favorite) |
| `PodcastDB` | FeedLibrary | Podcast episodes (podcastURL, duration, current playback position) |
| `VideoDB` | Libraries/YouTube | YouTube videos (videoId, views, likes, duration) |
| `SettingsDB` | SettingsLibrary | User preferences, subscription state |
| `CustomizationDB` | SettingsLibrary | Tab/feature customization |
| `RecentSearchDB` | SearchLibrary | Recent search queries (max 20) |

**Model protocols:**
- `ModelFavoritable` — delete non-favorites cleanup
- `ModelDuplicable` — iCloud deduplication on sync

## Data sources

- **WordPress RSS/XML** — News articles, podcasts (via `FeedLibrary/XMLParser`)
- **YouTube API** — Videos (via `Libraries/YouTube`)
- **SwiftData** — Local persistence with iCloud sync
- **Storage** — Key-value persistent storage (external Libraries package)

## Search system (SearchLibrary)

### Two-phase search

1. **Local (instant)** — SwiftData queries against `FeedDB`, `PodcastDB`, `VideoDB`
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
| `LocalSearchService` | SwiftData queries across all content types |
| `RemoteFeedSearchService` | WordPress API, classifies results by category |
| `SearchResultMerger` | Deduplication + merge, always sorts by pubDate |
| `RelevanceScorer` | Title/excerpt/category/recency scoring |
| `PortugueseLexicon` | Portuguese keyword mappings, stop words |

### Result classification (remote)

WordPress search returns mixed posts — always classify, never assume all results are news:
- `podcastURL` non-empty → `.podcast` (with full `PodcastDB` data)
- Otherwise → `.news`, including posts of the site's video category (`NewsCategoryMMTV`): they are
  articles. `.video` is only for YouTube videos (`VideoDB`)

Search results are **always sorted by pubDate descending** — no relevance sorting, newest first.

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

## Multi-platform

- **watchOS (`WatchApp/`)** — Minimal feed reader: `FeedMainViewModel` fetches news via `FeedLibrary` in pages of 20, stored with their HTML in `FeedDB.fullContent`. `PostContentParser` turns it into `PostBlock`s, keeping only the blocks known to be text; editors can hide any other block with the `ocultar-no-watch` CSS class. Paragraphs with a class of their own (notices) are left out too. `FavoritesSync` keeps the favorites equal to the iPhone's through WatchConnectivity (the latest change to each post wins; read status is never sent), and the post on screen, open or in the list, is offered to the iPhone by Handoff (`ReadingActivity`).
- **iOS Widget (`Widget/`)** — Timeline provider fetches latest posts (15 s deadline), downloads only the thumbnails the family shows in parallel (10 s timeout each) and downscales them with `WidgetImageDownscaler`, renders with `WidgetView`. Refreshes every 30 min (15 min after a failed or empty fetch, via `WidgetRefreshSchedule`) and falls back to the last good posts cached per family (`WidgetPostsCache`, Caches directory). Gallery previews use that cache only while it is under 5 min old; otherwise they fetch (4 s deadline), because families that aren't installed never get timeline reloads. Live Activities via `MacMagazineWidgetLiveActivity`.
- **watchOS Widget (`WatchWidget/`)** — Separate widget extension.
- **Widget data model** — `WidgetData` (postId, title, thumbnail, pubDate, link).
- macOS and visionOS via `#if os()` where needed. Primary targets: iOS and watchOS.

## External dependencies

### Private Libraries package (`https://github.com/cassio-rossi/Libraries.git`)

| Product | Purpose |
|---------|---------|
| `Analytics` | Event tracking (screen views, button taps) |
| `Logger` | Structured logging |
| `Network` | HTTP networking (async/await) |
| `Storage` | SwiftData wrapper (`Database`, `ModelContainer`) |
| `UIComponents` | Shared UI, `Themeable` protocol |
| `InApp` | StoreKit 2 / In-App Purchases |
| `YouTube` | YouTube API, `VideoDB` model |
| `Utilities` | Date formatting, obfuscation, helpers |
