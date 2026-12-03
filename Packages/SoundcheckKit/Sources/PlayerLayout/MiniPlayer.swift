/// The bar at the foot of the Take and folder lists (#67): what's loaded, leading back to its player screen.
public enum MiniPlayer {
    /// While a Take or folder is loaded, playing or paused.
    public static func shows(isLoaded: Bool) -> Bool { isLoaded }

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
