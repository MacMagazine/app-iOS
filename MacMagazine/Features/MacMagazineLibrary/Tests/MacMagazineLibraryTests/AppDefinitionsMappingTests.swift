import AnalyticsLibrary
import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("AppDefinitions Mapping Tests")
struct AppDefinitionsMappingTests {

    @Test("Should map each tab to its SF Symbol")
    func tabIcons() {
        #expect(AppTabs.live.icon == "antenna.radiowaves.left.and.right")
        #expect(AppTabs.news.icon == "newspaper")
        #expect(AppTabs.offers.icon == "tag")
        #expect(AppTabs.social.icon == "point.3.filled.connected.trianglepath.dotted")
        #expect(AppTabs.settings.icon == "gearshape")
        #expect(AppTabs.search.icon == "magnifyingglass")
    }

    @Test("Should map tabs to analytics screens, nil for tabs that report per section")
    func tabAnalyticsScreens() {
        #expect(AppTabs.settings.analyticsScreen?.name == AnalyticsConstants.Screen.settings.name)
        #expect(AppTabs.live.analyticsScreen?.name == AnalyticsConstants.Screen.live.name)
        #expect(AppTabs.search.analyticsScreen?.name == AnalyticsConstants.Screen.search.name)
        #expect(AppTabs.news.analyticsScreen?.name == nil)
        #expect(AppTabs.social.analyticsScreen?.name == nil)
    }

    @Test("Should give every news filter a non-empty icon")
    func newsIcons() {
        for filter in News.allCases {
            #expect(!filter.icon.isEmpty)
        }
        #expect(News.all.icon == "newspaper")
        #expect(News.highlights.icon == "medal.star.fill")
    }

    @Test("Should map each social section to its icon and analytics screen")
    func socialMappings() {
        #expect(Social.videos.icon == "play.tv")
        #expect(Social.podcast.icon == "play.rectangle")
        #expect(Social.instagram.icon == "photo.stack")
        #expect(Social.videos.analyticsScreen.name == AnalyticsConstants.Screen.socialVideos.name)
        #expect(Social.podcast.analyticsScreen.name == AnalyticsConstants.Screen.socialPodcast.name)
        #expect(Social.instagram.analyticsScreen.name == AnalyticsConstants.Screen.socialInstagram.name)
    }
}
