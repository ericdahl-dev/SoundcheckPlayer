import Testing

import HandSet

@Suite("Without Mixer Link: the USB returns to set by hand (#9)")
struct HandSetReturnsTests {
    @Test("Each mono Stem's channel is listed once, in channel order")
    func monoInOrder() {
        #expect(HandSetReturns(stems: [[3], [1]]).lines == ["Channel 1", "Channel 3"])
    }

    @Test("A stereo Stem's two channels read as one pair, in order with the rest")
    func stereoPair() {
        #expect(HandSetReturns(stems: [[17, 18], [1], [5, 6]]).lines
            == ["Channel 1", "Channels 5-6, a stereo pair", "Channels 17-18, a stereo pair"])
    }

    @Test("Two channels not side by side are listed as two, not as a stereo pair (#125)")
    func notSideBySide() {
        #expect(HandSetReturns(stems: [[1, 3]]).lines == ["Channels 1 and 3"])
    }

    @Test("A channel two Stems share is listed once, and a Stem with no channel adds nothing")
    func duplicatesAndUnassigned() {
        #expect(HandSetReturns(stems: [[2], [2], [], [7, 8], [7, 8]]).lines
            == ["Channel 2", "Channels 7-8, a stereo pair"])
    }

    @Test("The note says no mixer is set up and lists what to set by hand")
    func note() {
        #expect(HandSetReturns(stems: [[1], [17, 18]]).note == """
            No mixer is set up, so nothing was switched. On the mixer, set these to their USB return:
            • Channel 1
            • Channels 17-18, a stereo pair
            """)
    }

    @Test("The same list under another reason nothing was switched (#104)")
    func noteWithReason() {
        #expect(HandSetReturns(stems: [[3]]).note(why: "The mixer wasn't switched.") == """
            The mixer wasn't switched. On the mixer, set these to their USB return:
            • Channel 3
            """)
        #expect(HandSetReturns(stems: [[]]).note(why: "The mixer wasn't switched.") == nil)
    }

    @Test("Nothing to play, no note")
    func noNote() {
        #expect(HandSetReturns(stems: [[]]).note == nil)
    }
}
