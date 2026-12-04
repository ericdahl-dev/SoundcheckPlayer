import HandSet
import Playback

/// What the Mixer sheet lists (#65, #67): with no Mixer on an interface past 2 outputs, the USB returns to set by hand,
/// each with its Stem; and the Stems past the outputs.
public struct MixerSheet: Equatable, Sendable {
    /// A Stem's name and USB Channels, as the start notice's rule takes them (#125).
    public typealias Stem = HandSetReturns.Stem

    public struct Row: Equatable, Sendable {
        /// "5", "1-2" for a pair, "1 and 3" for two channels not side by side.
        public var channels: String
        /// The Stem's name; Stems on the same channels, joined: "Kick, Kick Sub".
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
            // The start notice's rule too (#125), so the two list the same returns.
            handSet = HandSetReturns(stems: stems, outputs: outputs, previewMixing: previewMixing).entries.map { entry in
                Row(channels: entry.label, name: entry.names.joined(separator: ", "))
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
