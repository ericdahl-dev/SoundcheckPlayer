import Testing

@testable import MixerSwitch

/// The rule behind Play on what's loaded and paused (UX-03 #166, UX-04 #167), with no Mixer: it runs on Linux too.
@Suite("Play on what's loaded resumes, or goes through the start flow again (UX-03, UX-04)")
struct ReplayRuleTests {
    @Test("With no Mixer set up, Play resumes: there's nothing to offer")
    func noMixer() {
        #expect(!ReplayRule.startsAgain(settled: SettledPlay(host: nil, switched: false), host: nil, pending: false))
    }

    @Test("A Mixer set up since the play began is offered the switch (#167)")
    func mixerSetUpSince() {
        #expect(ReplayRule.startsAgain(settled: SettledPlay(host: nil, switched: false), host: "10.0.0.1", pending: false))
    }

    @Test("A different Mixer address since the play began is offered the switch")
    func otherAddress() {
        #expect(ReplayRule.startsAgain(settled: SettledPlay(host: "10.0.0.1", switched: false), host: "10.0.0.2", pending: false))
    }

    @Test("A switch put back since the play began, by Restore or Forget, is offered again (#166)")
    func restoredSince() {
        #expect(ReplayRule.startsAgain(settled: SettledPlay(host: "10.0.0.1", switched: true), host: "10.0.0.1", pending: false))
    }

    @Test("Never while a switch is still pending, here or on another Mixer, even with a new address")
    func pending() {
        #expect(!ReplayRule.startsAgain(settled: SettledPlay(host: "10.0.0.1", switched: true), host: "10.0.0.1", pending: true))
        #expect(!ReplayRule.startsAgain(settled: SettledPlay(host: nil, switched: false), host: "10.0.0.1", pending: true))
    }

    @Test("Play without switching holds for the rest of the play, after a Restore or a new address")
    func declined() {
        #expect(!ReplayRule.startsAgain(settled: SettledPlay(host: "10.0.0.1", switched: true, declined: true), host: "10.0.0.1", pending: false))
        #expect(!ReplayRule.startsAgain(settled: SettledPlay(host: nil, switched: false, declined: true), host: "10.0.0.1", pending: false))
    }

    @Test("Pause and Play within one play resume: inputs already on USB, a Mixer not found, the device's own speaker")
    func sameMixerNothingPutBack() {
        #expect(!ReplayRule.startsAgain(settled: SettledPlay(host: "10.0.0.1", switched: false), host: "10.0.0.1", pending: false))
    }

    @Test("A new play, with nothing settled yet, goes through the start flow when a Mixer is set up")
    func newPlay() {
        #expect(ReplayRule.startsAgain(settled: nil, host: "10.0.0.1", pending: false))
        #expect(!ReplayRule.startsAgain(settled: nil, host: nil, pending: false))
    }
}
