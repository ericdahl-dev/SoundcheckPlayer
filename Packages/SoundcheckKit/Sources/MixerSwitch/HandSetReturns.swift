/// Without Mixer Link (#9): which USB returns the operator switches on by hand for what's about to play. Built from
/// the Stems' USB Channels, so it needs no Mixer and sends nothing.
public struct HandSetReturns: Equatable, Sendable {
    /// A mono Stem's channel, or a stereo Stem's two.
    public enum Entry: Hashable, Sendable, Comparable {
        case channel(Int)
        case pair(Int, Int)

        var first: Int {
            switch self {
            case .channel(let n), .pair(let n, _): n
            }
        }

        public static func < (a: Entry, b: Entry) -> Bool { a.first < b.first }

        /// "Channel 3", "Channels 17-18, a stereo pair".
        public var line: String {
            switch self {
            case .channel(let n): "Channel \(n)"
            case .pair(let left, let right): "Channels \(left)-\(right), a stereo pair"
            }
        }
    }

    /// What to set, in channel order.
    public let entries: [Entry]
    /// One line per entry: "Channel 3", "Channels 17-18, a stereo pair".
    public var lines: [String] { entries.map(\.line) }

    /// For the operator, shown as playback starts: the lines as a list under one sentence. Nil with nothing to set.
    public var note: String? {
        note(why: "No mixer is set up, so nothing was switched.")
    }

    /// The same list under another reason nothing was switched (#104). Nil with nothing to set.
    public func note(why: String) -> String? {
        guard !entries.isEmpty else { return nil }
        return (["\(why) On the mixer, set these to their USB return:"] + lines.map { "• \($0)" }).joined(separator: "\n")
    }

    /// `stems` holds each Stem's USB Channels, from 1: one for a mono Stem, two for a stereo pair.
    public init(stems: [[Int]]) {
        var entries = Set<Entry>()
        for channels in stems {
            if channels.count == 2 {
                entries.insert(.pair(channels[0], channels[1]))
            } else {
                for n in channels { entries.insert(.channel(n)) }
            }
        }
        self.entries = entries.sorted()
    }
}
