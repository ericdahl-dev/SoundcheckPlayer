/// One meter on the player screen (#25): a USB Channel, and what plays on it.
public struct MeterLane: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// A Stem plays here.
        case playing
        /// No Stem: drawn dimmed.
        case empty
        /// A Stem, but the interface has no output for it: marked, as it won't be heard.
        case unplayable
        /// A Stem heard in the preview mix (#39, #65): drawn as playing, with its own level, wherever its channel is.
        case inMix
    }

    /// Which half of a stereo Stem this is, drawn linked to the other.
    public enum Pair: Equatable, Sendable { case left, right }

    /// The USB Channel, from 1.
    public var channel: Int
    /// The Stem's name; nil on an empty channel.
    public var name: String?
    public var kind: Kind
    public var pair: Pair?

    public init(channel: Int, name: String?, kind: Kind, pair: Pair?) {
        self.channel = channel
        self.name = name
        self.kind = kind
        self.pair = pair
    }
}

/// Which meters the player screen shows, and how (#25). Pure, so it's tested without a screen.
public enum MeterLanes {
    /// A Stem as the meters see it: its name and the USB Channels (from 1) it plays on.
    public struct Stem: Equatable, Sendable {
        public var name: String
        public var usbChannels: [Int]

        public init(name: String, usbChannels: [Int]) {
            self.name = name
            self.usbChannels = usbChannels
        }
    }

    /// - Parameters:
    ///   - outputs: the interface's output count; nil before it's known, when nothing is marked unplayable.
    ///   - previewMix: every Stem is mixed to the outputs (#39), so every Stem's lane is in the mix, never unplayable.
    /// A lane for every USB Channel up to the last one with a Stem, so each meter sits at its channel's number.
    /// Channels with no Stem are empty; a Stem past the interface's outputs is unplayable. A stereo Stem on two
    /// channels next to each other is a linked pair. When two Stems claim a channel, the first wins.
    public static func lanes(stems: [Stem], outputs: Int?, previewMix: Bool = false) -> [MeterLane] {
        let last = stems.flatMap(\.usbChannels).max() ?? 0
        guard last > 0 else { return [] }
        var lanes = (1...last).map { MeterLane(channel: $0, name: nil, kind: .empty, pair: nil) }
        for stem in stems {
            let channels = stem.usbChannels.filter { $0 >= 1 }
            let linked = channels.count == 2 && channels[1] == channels[0] + 1
            for (half, channel) in channels.enumerated() where lanes[channel - 1].name == nil {
                let playable = outputs.map { channel <= $0 } ?? true
                let kind: MeterLane.Kind = previewMix ? .inMix : playable ? .playing : .unplayable
                lanes[channel - 1] = MeterLane(channel: channel, name: stem.name, kind: kind,
                                               pair: linked ? (half == 0 ? .left : .right) : nil)
            }
        }
        return lanes
    }
}
