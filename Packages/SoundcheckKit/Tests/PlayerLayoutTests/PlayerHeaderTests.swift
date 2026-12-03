import Testing

@testable import PlayerLayout

/// A loaded item on an interface, playing into a Mixer, unless a test changes it.
private func state(_ change: (inout PlayerState) -> Void = { _ in }) -> PlayerState {
    var state = PlayerState(isLoaded: true, isPlaying: true, interface: "X18/XR18", outputs: 18, sampleRate: 48_000,
                            previewOffered: false, previewMixing: false, mixer: "Skeyelab XR18", switched: "1-18",
                            unplayableChannels: 0, stemCount: 16)
    change(&state)
    return state
}

@Suite("The player screen's header: a dot and word, and one line (#67)")
struct PlayerHeaderTests {
    @Test("Playing, Paused, Ready (nothing loaded) and Preview (playing the preview mix)")
    func status() {
        #expect(PlayerHeader.status(state()) == .playing)
        #expect(PlayerHeader.status(state { $0.isPlaying = false }) == .paused)
        #expect(PlayerHeader.status(state { $0.isLoaded = false; $0.isPlaying = false }) == .ready)
        #expect(PlayerHeader.status(state { $0.previewMixing = true }) == .preview)
        #expect(PlayerHeader.status(state { $0.previewMixing = true; $0.isPlaying = false }) == .paused)
    }

    @Test("One line: the interface, its outputs past two, and its rate")
    func line() {
        #expect(PlayerHeader.line(state()) == "X18/XR18 · 18 out · 48 kHz")
        #expect(PlayerHeader.line(state { $0.interface = "iPhone speaker"; $0.outputs = 2; $0.sampleRate = 44_100 })
                == "iPhone speaker · 44.1 kHz")
        #expect(PlayerHeader.line(state { $0.isLoaded = false }) == "Press Play to open the audio interface")
    }
}
