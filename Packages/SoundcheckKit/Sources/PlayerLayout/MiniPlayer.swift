import Foundation

/// The bar at the foot of the Take and folder lists (#67): what's loaded, leading back to its player screen.
public enum MiniPlayer {
    /// What the bar leads back to: the player screen's description of what's loaded. Play on another Take or folder
    /// only asks; the bar changes when that one loads, so a Cancel at the switch question leaves it on what still
    /// plays (#122).
    public struct NowPlaying<Content> {
        /// What's loaded, as its player screen described it; nil with nothing to lead back to.
        public private(set) var content: Content?
        private var folder: URL?
        private var asked: (folder: URL, content: Content)?

        public init() {}

        /// Play was pressed on `content`'s screen. Nothing changes until its folder loads.
        public mutating func ask(_ content: Content, folder: URL) {
            asked = (folder, content)
        }

        /// `folder` loaded: the bar leads to it when a player screen asked for it.
        public mutating func loaded(_ folder: URL) {
            content = asked?.folder == folder ? asked?.content : nil
            self.folder = content == nil ? nil : folder
            asked = nil
        }

        /// Playback stopped, or the next item didn't load: nothing to lead back to.
        public mutating func stopped() {
            content = nil
            folder = nil
        }

        /// While what it leads to is the Take or folder loaded, playing or paused.
        public func shows(loaded: URL?) -> Bool {
            folder != nil && folder == loaded
        }
    }

    /// "Playing · 4:31 of 12:08".
    public static func line(isPlaying: Bool, seconds: Double, length: Double) -> String {
        "\(isPlaying ? "Playing" : "Paused") · \(clock(seconds)) of \(clock(length))"
    }

    /// Whole seconds as "4:31".
    static func clock(_ seconds: Double) -> String {
        let whole = Int(max(seconds, 0))
        return "\(whole / 60):" + (whole % 60 < 10 ? "0" : "") + "\(whole % 60)"
    }
}
