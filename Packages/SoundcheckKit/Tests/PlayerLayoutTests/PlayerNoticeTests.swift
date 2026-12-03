import Testing

@testable import PlayerLayout

private func state(_ change: (inout PlayerState) -> Void = { _ in }) -> PlayerState {
    var state = PlayerState(isLoaded: true, isPlaying: true, interface: "X18/XR18", outputs: 18, sampleRate: 48_000,
                            previewOffered: false, previewMixing: false, mixer: "Skeyelab XR18", switched: nil,
                            unplayableChannels: 0, stemCount: 16)
    change(&state)
    return state
}

@Suite("The player screen's notice about the switch, under its chips (#124)")
struct PlayerNoticeTests {
    private let notFound = "Mixer not found. Playing without switching inputs."

    @Test("What the start flow says about this screen's switch is shown while its Take or folder is loaded, playing or paused")
    func shown() {
        #expect(PlayerNotice.line(state { $0.notice = notFound }) == notFound)
        #expect(PlayerNotice.line(state { $0.notice = notFound; $0.isPlaying = false }) == notFound)
    }

    @Test("Nothing to say, nothing shown; and not on a screen whose Take or folder isn't the one loaded")
    func hidden() {
        #expect(PlayerNotice.line(state()) == nil)
        #expect(PlayerNotice.line(state { $0.notice = notFound; $0.isLoaded = false; $0.isPlaying = false }) == nil)
    }
}
