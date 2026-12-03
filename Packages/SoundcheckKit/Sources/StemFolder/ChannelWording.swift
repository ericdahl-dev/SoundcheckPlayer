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
}
