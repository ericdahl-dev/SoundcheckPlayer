import Testing

@testable import Playback

/// Which output a Mac plays to (#10): the interface the operator chose, remembered by its Core Audio UID.
struct OutputChoiceTests {
    let speakers = OutputChoice.Output(uid: "BuiltInSpeakerDevice", name: "MacBook Pro Speakers", outputs: 2)
    let xr18 = OutputChoice.Output(uid: "AppleUSBAudioEngine:BEHRINGER:X18/XR18:1", name: "X18/XR18", outputs: 18)

    @Test func theRememberedOutputWhenItIsConnected() {
        #expect(OutputChoice.pick(remembered: speakers.uid, from: [xr18, speakers]) == speakers)
    }

    /// Nothing chosen yet: the interface with the most outputs, the mixer rather than the Mac's speakers.
    @Test func theMostOutputsWhenNothingIsRemembered() {
        #expect(OutputChoice.pick(remembered: nil, from: [speakers, xr18]) == xr18)
    }

    /// The chosen interface is unplugged: play to the biggest one there is.
    @Test func theMostOutputsWhenTheRememberedOneIsGone() {
        #expect(OutputChoice.pick(remembered: "AppleUSBAudioEngine:Focusrite:Scarlett:1", from: [speakers, xr18]) == xr18)
    }

    /// Equal outputs: the first Core Audio lists.
    @Test func theFirstListedOnATie() {
        let headphones = OutputChoice.Output(uid: "Headphones", name: "External Headphones", outputs: 2)
        #expect(OutputChoice.pick(remembered: nil, from: [headphones, speakers]) == headphones)
    }

    @Test func noneWhenNothingIsConnected() {
        #expect(OutputChoice.pick(remembered: speakers.uid, from: []) == nil)
    }
}
