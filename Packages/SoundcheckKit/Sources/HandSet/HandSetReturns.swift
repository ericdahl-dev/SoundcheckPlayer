/// Without Mixer Link (#9): which USB returns the operator switches on by hand for what's about to play. Built from
/// the Stems' USB Channels, so it needs no Mixer and sends nothing. The one rule for both the start notice and the
/// Mixer sheet (#125), so the two always list the same returns.
public struct HandSetReturns: Equatable, Sendable {
    public struct Stem: Equatable, Sendable {
        public var name: String
        /// From 1: one for mono, two for a stereo pair.
        public var channels: [Int]

        public init(name: String, channels: [Int]) {
            self.name = name
            self.channels = channels
        }
    }

    /// One return, or one stereo pair, with the Stems that play on it.
    public struct Entry: Equatable, Sendable {
        public let channels: [Int]
        public let names: [String]

        /// Two channels side by side, as a stereo Stem is recorded.
        var isPair: Bool { channels.count == 2 && channels[1] == channels[0] + 1 }

        /// "5", "1-2"; two channels not side by side as "1 and 3", not a pair.
        public var label: String {
            isPair ? "\(channels[0])-\(channels[1])" : channels.map(String.init).joined(separator: " and ")
        }

        /// "Channel 3", "Channels 17-18, a stereo pair", "Channels 1 and 3".
        public var line: String {
            channels.count == 1 ? "Channel \(label)" : "Channels \(label)" + (isPair ? ", a stereo pair" : "")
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

    /// 2 outputs or fewer: a phone's or Mac's own speaker, not an interface wired to the mixer, so nothing played
    /// reaches it. The one threshold for the hand-set list and the start flow's switch (#164). Nil: not known yet.
    public static func isOwnSpeaker(outputs: Int?) -> Bool {
        outputs.map { $0 <= 2 } ?? false
    }

    /// The returns to set for `stems`, in channel order. A Stem with a channel past the interface's `outputs` is left
    /// out, as it won't play; Stems on the same channels are one entry. Nothing on 2 outputs or fewer (a phone's own
    /// speaker) or while preview mixing, where nothing goes to the mixer. `outputs` nil: not known yet, nothing left out.
    public init(stems: [Stem], outputs: Int?, previewMixing: Bool) {
        if previewMixing || Self.isOwnSpeaker(outputs: outputs) {
            entries = []
            return
        }
        let playing = stems.filter { stem in
            !stem.channels.isEmpty && !stem.channels.contains { channel in outputs.map { channel > $0 } ?? false }
        }
        var merged: [(channels: [Int], names: [String])] = []
        for stem in playing {
            if let i = merged.firstIndex(where: { $0.channels == stem.channels }) {
                merged[i].names.append(stem.name)
            } else {
                merged.append((stem.channels, [stem.name]))
            }
        }
        entries = merged.sorted { $0.channels[0] < $1.channels[0] }.map { Entry(channels: $0.channels, names: $0.names) }
    }

    /// `stems` holds each Stem's USB Channels, from 1: one for a mono Stem, two for a stereo pair.
    public init(stems: [[Int]], outputs: Int? = nil, previewMixing: Bool = false) {
        self.init(stems: stems.map { Stem(name: "", channels: $0) }, outputs: outputs, previewMixing: previewMixing)
    }
}
