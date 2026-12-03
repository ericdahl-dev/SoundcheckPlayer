/// Dragging the playhead, or tapping the progress line, to jump within a Take or a Folder of Stems (#75).
public enum PlayheadScrub {
    /// Where a touch on the line lands.
    public struct Target: Equatable, Sendable {
        /// In Take frames.
        public var frame: Int
        /// The index of the Marker it snapped to, if any.
        public var marker: Int?

        public init(frame: Int, marker: Int? = nil) {
            self.frame = frame
            self.marker = marker
        }
    }

    /// How close to a Marker tick, in points, a touch snaps to the Marker.
    public static let snapDistance: Double = 8

    /// The frame `x` points along a line `width` wide stands for, clamped to the Take, or the nearest Marker's exact
    /// frame when its tick is within `snapDistance`. Markers past the length have no tick and never catch it.
    public static func target(x: Double, width: Double, length: Int, markers: [Int]) -> Target {
        guard width > 0, length > 0 else { return Target(frame: 0) }
        let x = min(max(x, 0), width)
        let nearest = markers.enumerated()
            .filter { (0...length).contains($0.element) }
            .map { (index: $0.offset, frame: $0.element, distance: abs(Double($0.element) / Double(length) * width - x)) }
            .min { $0.distance < $1.distance }
        if let nearest, nearest.distance <= snapDistance {
            return Target(frame: nearest.frame, marker: nearest.index)
        }
        return Target(frame: Int((x / width * Double(length)).rounded()))
    }

    /// How far a touch moves, in points, before it's a drag rather than a tap.
    public static let tapSlop: Double = 4

    /// One touch on the line, from finger down to release. A tap jumps to where it lands; a drag also shows, while it
    /// moves, where it would land (the head and the clock follow the finger). Either jumps only on release.
    public struct Touch: Equatable, Sendable {
        public let startX: Double
        public private(set) var isDrag = false

        private var x: Double

        public init(startX: Double) {
            self.startX = startX
            x = startX
        }

        /// Once a drag, a drag until release, even back near where it started.
        public mutating func move(to x: Double) {
            self.x = x
            if abs(x - startX) >= PlayheadScrub.tapSlop { isDrag = true }
        }

        /// Where the head and the clock show while dragging; nil for a tap, so they don't flicker.
        public func preview(width: Double, length: Int, markers: [Int]) -> Target? {
            isDrag ? PlayheadScrub.target(x: x, width: width, length: length, markers: markers) : nil
        }

        /// Where to jump on release.
        public func release(at x: Double, width: Double, length: Int, markers: [Int]) -> Target {
            PlayheadScrub.target(x: x, width: width, length: length, markers: markers)
        }
    }

    /// How far one VoiceOver swipe on the line moves.
    public static let stepSeconds: Double = 10

    /// VoiceOver's adjustable step: 10 s forward or back, kept within the Take.
    public static func step(position: Int, forward: Bool, sampleRate: Double, length: Int) -> Int {
        let step = Int((stepSeconds * sampleRate).rounded())
        return min(max(position + (forward ? step : -step), 0), max(length, 0))
    }

    /// The line's VoiceOver value: "1 minute 23 seconds of 4 minutes".
    public static func spoken(position: Int, length: Int, sampleRate: Double) -> String {
        let rate = max(sampleRate, 1)
        return "\(words(seconds: Int(Double(position) / rate))) of \(words(seconds: Int(Double(length) / rate)))"
    }

    private static func words(seconds total: Int) -> String {
        let parts = [(total / 3600, "hour"), (total / 60 % 60, "minute"), (total % 60, "second")]
            .filter { $0.0 > 0 }
            .map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }
        return parts.isEmpty ? "0 seconds" : parts.joined(separator: " ")
    }
}
