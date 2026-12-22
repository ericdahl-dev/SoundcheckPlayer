import Testing

import ShowLink

/// The fixed values for "Get ShowRecorder" and "Open ShowRecorder", and their words. A wrong digit would send people
/// to another app's page or lose the campaign count, so each is pinned here.
@Suite("The ShowRecorder store link and the words on its button")
struct ShowRecorderStoreLinkTests {
    @Test("The product page is ShowRecorder's App Store ID")
    func itemIdentifier() {
        #expect(ShowRecorderStoreLink.itunesItemIdentifier == "6820213310")
    }

    @Test("The campaign token counts the visit as SoundcheckPlayer's")
    func campaignToken() {
        #expect(ShowRecorderStoreLink.campaignToken == "sp-app")
    }

    @Test("The provider token is the developer's App Store Connect one")
    func providerToken() {
        #expect(ShowRecorderStoreLink.providerToken == "117729664")
    }

    @Test("iOS asks whether ShowRecorder is installed by its scheme, with no path")
    func scheme() {
        #expect(ShowRecorderStoreLink.urlScheme == "showrecorder")
        #expect(ShowRecorderStoreLink.openURLString == "showrecorder://")
    }

    @Test("The Mac finds ShowRecorder by its bundle identifier")
    func bundleIdentifier() {
        #expect(ShowRecorderStoreLink.bundleIdentifier == "dev.ericdahl.ShowRecorder")
    }

    @Test("The button says Open when ShowRecorder is installed and Get when it isn't")
    func labels() {
        #expect(ShowLinkWording.openShowRecorder == "Open ShowRecorder")
        #expect(ShowLinkWording.getShowRecorder == "Get ShowRecorder")
    }

    @Test("While playing, the button says what to do to use it")
    func pauseToOpen() {
        #expect(ShowLinkWording.pauseToOpen == "Pause to open ShowRecorder")
    }

    @Test("When the App Store page can't load, the note says so and what to check, with no web address")
    func storeFailed() {
        #expect(ShowLinkWording.storeFailed == "Couldn't open the App Store. Check your internet connection and try again.")
        #expect(!ShowLinkWording.storeFailed.contains("http"))
    }
}
