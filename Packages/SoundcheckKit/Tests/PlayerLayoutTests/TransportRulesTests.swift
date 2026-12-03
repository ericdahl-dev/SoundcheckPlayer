import Testing

@testable import PlayerLayout

@Suite("The transport's Marker jumps and progress line (#67)")
struct TransportRulesTests {
    @Test("No Markers (a Folder of Stems, or a Take without any): the Marker buttons skip -10 s / +10 s, live once loaded (#68); with Markers they're Marker jumps, live once loaded")
    func markerJumps() {
        #expect(TransportRules.markerJumps(markerCount: 0, isLoaded: true) == .skips(live: true))
        #expect(TransportRules.markerJumps(markerCount: 0, isLoaded: false) == .skips(live: false), "full color, live after Play")
        #expect(TransportRules.markerJumps(markerCount: 5, isLoaded: true) == .live)
        #expect(TransportRules.markerJumps(markerCount: 5, isLoaded: false) == .waiting, "full color, live after Play")
    }

    @Test("The progress line: where playback is, and a tick at each Marker, as shares of the length")
    func progress() {
        #expect(TransportRules.progress(position: 24_000, length: 96_000) == 0.25)
        #expect(TransportRules.progress(position: 200_000, length: 96_000) == 1, "never past the end")
        #expect(TransportRules.progress(position: 10, length: 0) == 0, "nothing to play")
        #expect(TransportRules.ticks(markers: [0, 48_000, 96_000, 120_000], length: 96_000) == [0, 0.5, 1])
    }

    @Test("The Marker playing: the last one at or before the position; none before the first")
    func markerPlaying() {
        #expect(TransportRules.markerPlaying(markers: [100, 200, 300], position: 250) == 1)
        #expect(TransportRules.markerPlaying(markers: [100, 200, 300], position: 200) == 1)
        #expect(TransportRules.markerPlaying(markers: [100, 200, 300], position: 50) == nil)
        #expect(TransportRules.markerPlaying(markers: [], position: 50) == nil)
    }

    @Test("Dragging the playhead, the Marker strip highlights the Marker under the scrub, or the one it snapped to, not the one playing before the drag (#81)")
    func markerHighlighted() {
        let markers = [100, 200, 300]
        #expect(TransportRules.markerHighlighted(markers: markers, position: 150, scrubFrame: 320) == 2, "dragged past the last")
        #expect(TransportRules.markerHighlighted(markers: markers, position: 320, scrubFrame: 200) == 1, "snapped to a tick")
        #expect(TransportRules.markerHighlighted(markers: markers, position: 250, scrubFrame: 50) == nil, "before the first")
        #expect(TransportRules.markerHighlighted(markers: markers, position: 250, scrubFrame: nil) == 1, "no drag: the one playing")
    }
}
