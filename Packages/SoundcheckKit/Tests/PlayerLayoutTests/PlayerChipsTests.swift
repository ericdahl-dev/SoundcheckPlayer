import Testing

@testable import PlayerLayout

private func state(_ change: (inout PlayerState) -> Void = { _ in }) -> PlayerState {
    var state = PlayerState(isLoaded: true, isPlaying: true, interface: "X18/XR18", outputs: 18, sampleRate: 48_000,
                            previewOffered: false, previewMixing: false, mixer: "Skeyelab XR18", switched: "1-18",
                            unplayableChannels: 0, stemCount: 16)
    change(&state)
    return state
}

private func shown(_ state: PlayerState) -> [String] {
    PlayerChips.chips(for: state).map { "\($0.kind):\($0.tone):\($0.text)" }
}

@Suite("The player screen's status chips: Mixer, Routing, Stems (#67)")
struct PlayerChipsTests {
    @Test("Playing into a Mixer: three quiet chips, its name, what's on USB and the Stems (panel b)")
    func playingIntoMixer() {
        #expect(shown(state()) == ["mixer:quiet:Skeyelab XR18", "routing:quiet:1-18 on USB", "stems:quiet:16 Stems"])
    }

    @Test("A Mixer set up, nothing switched yet: the routing chip says so")
    func notSwitched() {
        #expect(shown(state { $0.switched = nil; $0.stemCount = 1 })
                == ["mixer:quiet:Skeyelab XR18", "routing:quiet:Not switched", "stems:quiet:1 Stem"])
    }

    @Test("A switch the Mixer didn't confirm: the routing chip says so, filled, and never says on USB (#124)")
    func switchNotConfirmed() {
        #expect(shown(state { $0.switched = nil; $0.switchUnconfirmed = true })
                == ["mixer:quiet:Skeyelab XR18", "routing:warning:Not confirmed", "stems:quiet:16 Stems"])
    }

    @Test("Part of a switch confirmed: the chip names only the channels the Mixer read back, and stays filled (#124)")
    func switchPartlyConfirmed() {
        #expect(shown(state { $0.switched = "1-8"; $0.switchUnconfirmed = true })
                == ["mixer:quiet:Skeyelab XR18", "routing:warning:1-8 on USB", "stems:quiet:16 Stems"])
    }

    @Test("Preview on the phone's speaker: a filled Preview on chip, tapped to turn it off, and No mixer (panel c)")
    func preview() {
        let preview = state { $0.mixer = nil; $0.switched = nil; $0.outputs = 2; $0.previewOffered = true; $0.previewMixing = true }
        #expect(shown(preview) == ["previewOn:info:Preview on", "mixer:quiet:No mixer"])
    }

    @Test("No Mixer on an interface past 2 outputs, Stems past them: two filled chips carry the problems (panel d1)")
    func noMixerOnInterface() {
        let noMixer = state { $0.mixer = nil; $0.switched = nil; $0.isPlaying = false; $0.unplayableChannels = 4 }
        #expect(shown(noMixer) == ["handSet:warning:Set USB by hand", "wontPlay:warning:4 won't play"])
    }

    @Test("Past the outputs with the preview turned off: won't play, and a Preview off chip beside it")
    func previewTurnedOff() {
        let off = state { $0.mixer = nil; $0.switched = nil; $0.outputs = 2; $0.previewOffered = true; $0.unplayableChannels = 20 }
        #expect(shown(off) == ["wontPlay:warning:20 won't play", "previewOff:quiet:Preview off", "mixer:quiet:No mixer"])
    }

    @Test("A Mixer set up but Stems past the outputs: the problem first, then the Mixer")
    func mixerAndWontPlay() {
        #expect(shown(state { $0.unplayableChannels = 1 }) == ["wontPlay:warning:1 won't play", "mixer:quiet:Skeyelab XR18"])
    }

    @Test("Nothing loaded yet: the Mixer and the Stems, nothing about outputs")
    func notLoaded() {
        let idle = state { $0.isLoaded = false; $0.isPlaying = false; $0.outputs = nil; $0.interface = nil; $0.mixer = nil; $0.switched = nil }
        #expect(shown(idle) == ["mixer:quiet:No mixer", "stems:quiet:16 Stems"])
    }
}

@Suite("The hand-set USB chip (#65)")
struct HandSetChipTests {
    @Test("Shown with no Mixer on 18 outputs; hidden on 2 or fewer, in the preview, with a Mixer, or before the interface is known")
    func shows() {
        #expect(PlayerChips.offersHandSet(outputs: 18, previewMixing: false, mixerSetUp: false))
        #expect(!PlayerChips.offersHandSet(outputs: 2, previewMixing: false, mixerSetUp: false))
        #expect(!PlayerChips.offersHandSet(outputs: 1, previewMixing: false, mixerSetUp: false))
        #expect(!PlayerChips.offersHandSet(outputs: 18, previewMixing: true, mixerSetUp: false))
        #expect(!PlayerChips.offersHandSet(outputs: 18, previewMixing: false, mixerSetUp: true))
        #expect(!PlayerChips.offersHandSet(outputs: nil, previewMixing: false, mixerSetUp: false))
    }
}
