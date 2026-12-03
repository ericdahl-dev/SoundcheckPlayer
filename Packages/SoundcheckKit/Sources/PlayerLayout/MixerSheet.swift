import Playback

/// What the Mixer sheet lists (#65, #67): with no Mixer on an interface past 2 outputs, the USB returns to set by hand,
/// each with its Stem; and the Stems past the outputs.
public struct MixerSheet: Equatable, Sendable {
    /// "5", "1-2"; a pair not side by side as "1 and 3".
    static func label(_ channels: [Int]) -> String {
        channels.count == 2 && channels[1] == channels[0] + 1 ? "\(channels[0])-\(channels[1])"
            : channels.map(String.init).joined(separator: " and ")
    }

    public struct Stem: Equatable, Sendable {
        public var name: String
        /// From 1: one for mono, two for a stereo pair.
        public var channels: [Int]

        public init(name: String, channels: [Int]) {
            self.name = name
            self.channels = channels
        }
    }

    public struct Row: Equatable, Sendable {
        /// "5", or "1-2" for a pair.
        public var channels: String
        public var name: String

        public init(channels: String, name: String) {
            self.channels = channels
            self.name = name
        }
    }

    public struct WontPlay: Equatable, Sendable {
        /// "19-22".
        public var channels: String
        public var names: [String]

        public init(channels: String, names: [String]) {
            self.channels = channels
            self.names = names
        }
    }

    public let handSet: [Row]
    public let wontPlay: WontPlay?

    public init(stems: [Stem], outputs: Int?, mixerSetUp: Bool, previewMixing: Bool) {
        let ordered = stems.filter { !$0.channels.isEmpty }.sorted { $0.channels[0] < $1.channels[0] }
        let past = outputs.map { last in ordered.filter { $0.channels.contains { $0 > last } } } ?? []
        if PlayerChips.offersHandSet(outputs: outputs, previewMixing: previewMixing, mixerSetUp: mixerSetUp) {
            handSet = ordered.filter { stem in !past.contains(stem) }.map { stem in
                Row(channels: Self.label(stem.channels), name: stem.name)
            }
        } else {
            handSet = []
        }
        if previewMixing || past.isEmpty {
            wontPlay = nil
        } else {
            let channels = past.flatMap(\.channels).filter { $0 > (outputs ?? 0) }
            wontPlay = WontPlay(channels: PlaybackStatus.ranges(channels).replacingOccurrences(of: "–", with: "-"),
                                names: past.map(\.name))
        }
    }
}
