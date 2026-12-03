/// What the screen says about a Stem's channels (#36): the note under a moved Stem, and channel numbers for VoiceOver.
public enum ChannelWording {
    /// Channel numbers as VoiceOver reads them: "Channel 3", "Channels 1 and 2", or "Not assigned".
    public static func spoken(_ channels: [Int]) -> String {
        switch channels.count {
        case 0: "Not assigned"
        case 1: "Channel \(channels[0])"
        default: "Channels \(channels.dropLast().map(String.init).joined(separator: ", ")) and \(channels.last!)"
        }
    }

    /// Whether a Mixer summary such as "Channels 1-16" or "Channel 3" takes "are" rather than "is".
    public static func isPlural(_ summary: String) -> Bool {
        summary.hasPrefix("Channels") || summary.contains(" and ")
    }

    /// Why a Stem isn't on its own number, and where it went; nil when it is.
    public static func note(_ assignment: ChannelAssignment) -> String? {
        let place = assignment.channels.map(String.init).joined(separator: "-")
        switch assignment.note {
        case .numberTaken(let n): return "Another Stem is numbered \(n), so this one moved to \(place)."
        case .pairDidNotFit(let n): return "Stereo: \(n) and \(n + 1) aren't both free, so it moved to \(place)."
        case .noFreeChannel: return "No free channel, so it won't play."
        case nil: return nil
        }
    }

    /// A place on the mapping screen's channel menu (#23): "3-4", or "3-4, used by Snare.wav" when a file is there.
    public static func choice(_ choice: ChannelChoice) -> String {
        let place = choice.channels.map(String.init).joined(separator: "-")
        return choice.takenBy.isEmpty ? place : "\(place), used by \(list(choice.takenBy))"
    }

    /// What to fix before Play (#23): channels two files play on, then channels past the interface's outputs (past 32
    /// with no interface).
    public static func conflicts(collisions: [Int: [String]], channelsPastOutputs: [Int], outputCount: Int?) -> [String] {
        var lines = collisions.sorted { $0.key < $1.key }.map { "Channel \($0.key) plays \(list($0.value)) together." }
        if !channelsPastOutputs.isEmpty {
            let limit = outputCount.map { "the interface has \($0) output\($0 == 1 ? "" : "s")" }
                ?? "there are only \(ChannelRules.defaultChannelLimit) channels"
            lines.append("\(spoken(channelsPastOutputs)) won't play: \(limit).")
        }
        return lines
    }

    /// "A", "A and B", "A, B and C".
    private static func list(_ items: [String]) -> String {
        items.count < 2 ? items.joined() : items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
}
