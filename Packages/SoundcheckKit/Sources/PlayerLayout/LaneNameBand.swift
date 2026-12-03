import Playback

/// A Folder of Stems' names in a band under the lanes (#67), kept in SoundcheckPlayer (ShowKit's MeterGrid unchanged).
public enum LaneNameBand {
    /// One name in the band: over one lane, or centered on a stereo pair's two.
    public struct Label: Equatable, Sendable {
        public var name: String
        public var firstChannel: Int
        public var laneCount: Int
        /// A Stem that won't play: its name at 55%.
        public var dimmed: Bool

        public init(name: String, firstChannel: Int, laneCount: Int, dimmed: Bool) {
            self.name = name
            self.firstChannel = firstChannel
            self.laneCount = laneCount
            self.dimmed = dimmed
        }
    }

    public static let shortest = 64.0
    public static let tallest = 110.0
    /// Room under a name's foot, above whatever follows the band.
    public static let padding = 4.0
    /// From the numbers to the band, the mockup's 3 pt from a lane's number to its name.
    public static let gapUnderNumbers = 3.0

    /// For a Folder of Stems with a name to show. A Take keeps ShowKit's chips, with its Mixer colors.
    public static func shows(isFolder: Bool, lanes: [MeterLane]) -> Bool {
        isFolder && lanes.contains { $0.name != nil }
    }

    /// One label per Stem: a stereo pair's left lane carries it across both.
    public static func labels(_ lanes: [MeterLane]) -> [Label] {
        lanes.compactMap { lane in
            guard let name = lane.name, lane.pair != .right else { return nil }
            return Label(name: name, firstChannel: lane.channel, laneCount: lane.pair == .left ? 2 : 1,
                         dimmed: lane.kind == .unplayable)
        }
    }

    public static func pointSize(laneWidth: Double) -> Double { min(13, laneWidth - 1) }

    /// The longest name's length up the band, within 64-110 pt; a longer name gets an ellipsis.
    public static func height(names: [String], pointSize: Double) -> Double {
        let longest = names.map { length(of: $0, pointSize: pointSize) }.max() ?? 0
        return min(max(longest + padding, shortest), tallest)
    }

    /// Where a name may run, from the band's top: every name hangs from the top, just under the numbers, so a short
    /// name ("Drums") still touches its lane, as the longest does; a name too long for the room gets an ellipsis.
    public static func nameRoom(bandHeight: Double) -> ClosedRange<Double> { 0...(bandHeight - padding) }

    /// About how long `name` runs up the band at `pointSize`: never shorter than SF semibold, and closer to it than
    /// `LaneNames.width`, whose one width for every lowercase letter left a band 30 pt taller than its longest name
    /// (#67). Per point, from SF semibold's own widths ("i" is a quarter of an "m"), plus the tracking SF Text adds at
    /// a name's small sizes, about 0.65 pt a character.
    public static func length(of name: String, pointSize: Double) -> Double {
        let perPoint = name.reduce(0) { total, character in
            total + (perPointWidths.first { $0.characters.contains(character) }?.width ?? defaultWidth)
        }
        return perPoint * pointSize + Double(name.count) * trackingPerCharacter
    }

    private static let perPointWidths: [(characters: String, width: Double)] = [
        ("ijlI.,:;'| ", 0.25), ("frt", 0.35), ("()-", 0.45), ("acekszvxy", 0.54), ("bdghnopqu", 0.59),
        ("EFJLPT", 0.62), ("mwMW", 0.95), ("OQ&", 0.75),
    ]
    /// Other capitals and digits, and anything else.
    private static let defaultWidth = 0.72
    private static let trackingPerCharacter = 0.7
}
