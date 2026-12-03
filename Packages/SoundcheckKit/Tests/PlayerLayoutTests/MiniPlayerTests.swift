import Testing

@testable import PlayerLayout

@Suite("The mini player bar in the Take and folder lists (#67)")
struct MiniPlayerTests {
    @Test("Shown while something is loaded, playing or paused; hidden with nothing loaded")
    func shows() {
        #expect(MiniPlayer.shows(isLoaded: true))
        #expect(!MiniPlayer.shows(isLoaded: false))
    }

    @Test("Its line: playing or paused, where, and the length (panel g)")
    func line() {
        #expect(MiniPlayer.line(isPlaying: true, seconds: 271, length: 728) == "Playing · 4:31 of 12:08")
        #expect(MiniPlayer.line(isPlaying: false, seconds: 42.9, length: 728) == "Paused · 0:42 of 12:08")
    }
}
