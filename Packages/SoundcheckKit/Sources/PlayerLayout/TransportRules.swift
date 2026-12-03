/// The player screen's transport (#67), as on ShowRecorder's record screen: Start, the Marker jumps (or with no Markers,
/// -10 s / +10 s skips, #68) either side of an 88 pt Play, and a progress line with a tick at each Marker.
public enum TransportRules {
    public enum MarkerJumps: Equatable, Sendable {
        /// Jumps to the Markers.
        case live
        /// Markers, but nothing loaded yet: full color, live after Play.
        case waiting
        /// No Markers (a Folder of Stems, or a Take without any): the buttons skip back and forward 10 s instead (#68),
        /// in place, so Play never moves; live once something is loaded.
        case skips(live: Bool)
    }

    public static func markerJumps(markerCount: Int, isLoaded: Bool) -> MarkerJumps {
        markerCount == 0 ? .skips(live: isLoaded) : isLoaded ? .live : .waiting
    }

    /// Where playback is, from 0 to 1 of the length.
    public static func progress(position: Int, length: Int) -> Double {
        guard length > 0 else { return 0 }
        return min(max(Double(position) / Double(length), 0), 1)
    }

    /// Each Marker within the length, as a share of it, for the ticks on the progress line.
    public static func ticks(markers: [Int], length: Int) -> [Double] {
        guard length > 0 else { return [] }
        return markers.filter { (0...length).contains($0) }.map { Double($0) / Double(length) }
    }

    /// The index of the Marker playing: the last at or before `position` (Markers in order); nil before the first.
    public static func markerPlaying(markers: [Int], position: Int) -> Int? {
        markers.lastIndex { $0 <= position }
    }

    /// The Marker the strip highlights (#81): while the playhead is dragged, the one under the scrub position (a snapped
    /// Marker's frame is its own); otherwise the one playing.
    public static func markerHighlighted(markers: [Int], position: Int, scrubFrame: Int?) -> Int? {
        markerPlaying(markers: markers, position: scrubFrame ?? position)
    }
}
