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
    /// Room at each end of a name written up the band.
    public static let padding = 8.0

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
        let longest = names.map { LaneNames.width(of: $0, pointSize: pointSize) }.max() ?? 0
        return min(max(longest + 2 * padding, shortest), tallest)
    }
}
