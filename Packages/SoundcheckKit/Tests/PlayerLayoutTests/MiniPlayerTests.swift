import Foundation
import Testing

@testable import PlayerLayout

@Suite("The mini player bar in the Take and folder lists (#67)")
struct MiniPlayerTests {
    private let takeA = URL(filePath: "/Shows/Gig/Take 1")
    private let takeB = URL(filePath: "/Shows/Gig/Take 2")

    /// Take A, asked for and loaded.
    private func playingA() -> MiniPlayer.NowPlaying<String> {
        var now = MiniPlayer.NowPlaying<String>()
        now.ask("Take 1", folder: takeA)
        now.loaded(takeA)
        return now
    }

    @Test("Hidden with nothing loaded, and while the first Play is still being answered")
    func nothingLoaded() {
        var now = MiniPlayer.NowPlaying<String>()
        #expect(!now.shows(loaded: nil) && now.content == nil)
        now.ask("Take 1", folder: takeA)
        #expect(!now.shows(loaded: nil) && now.content == nil)
    }

    @Test("Shown while what was asked for is loaded, playing or paused, leading back to it")
    func shows() {
        let now = playingA()
        #expect(now.shows(loaded: takeA) && now.content == "Take 1")
    }

    @Test("Play on another Take, then Cancel at the switch question: the first Take still plays, and the bar stays on it (#122)")
    func cancelKeepsTheBar() {
        var now = playingA()
        now.ask("Take 2", folder: takeB)
        // Canceled: nothing loads, and Take 1 is still the one loaded.
        #expect(now.shows(loaded: takeA))
        #expect(now.content == "Take 1")
    }

    @Test("Play on another Take that then loads: the bar leads to that one (#122)")
    func theNextOneLoads() {
        var now = playingA()
        now.ask("Take 2", folder: takeB)
        now.stopped()   // the player stops the first before it loads the second
        now.loaded(takeB)
        #expect(now.shows(loaded: takeB) && now.content == "Take 2")
        #expect(!now.shows(loaded: takeA))
    }

    @Test("After a stop, or when the next one doesn't load, the bar has nothing to lead to (#122)")
    func stopped() {
        var now = playingA()
        now.stopped()
        #expect(now.content == nil && !now.shows(loaded: nil) && !now.shows(loaded: takeA))

        now = playingA()
        now.ask("Take 2", folder: takeB)
        now.stopped()   // Take 2 couldn't be opened: the player stopped Take 1 and loaded nothing
        #expect(now.content == nil && !now.shows(loaded: nil))
    }

    @Test("A folder nobody asked for on a player screen loads with nothing to lead back to")
    func notAskedFor() {
        var now = playingA()
        now.stopped()
        now.loaded(takeB)
        #expect(now.content == nil && !now.shows(loaded: takeB))
    }

    @Test("Its line: playing or paused, where, and the length (panel g)")
    func line() {
        #expect(MiniPlayer.line(isPlaying: true, seconds: 271, length: 728) == "Playing · 4:31 of 12:08")
        #expect(MiniPlayer.line(isPlaying: false, seconds: 42.9, length: 728) == "Paused · 0:42 of 12:08")
    }
}
