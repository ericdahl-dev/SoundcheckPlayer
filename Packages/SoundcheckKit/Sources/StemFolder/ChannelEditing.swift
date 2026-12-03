/// One place a file can be put on the mapping screen: its channels, and the other files already there.
public struct ChannelChoice: Equatable, Sendable {
    public var channels: [Int]
    public var takenBy: [String]

    public init(channels: [Int], takenBy: [String]) {
        self.channels = channels
        self.takenBy = takenBy
    }
}

/// The mapping screen's rules (#23). Picking a channel moves only that file: when two files end up on one channel,
/// both are flagged and the operator decides, before Play.
public enum ChannelEditing {
    /// Where a file can go: each channel for a mono file, each pair n and n+1 for a stereo file, up to `limit`.
    public static func choices(for file: String, channelCount: Int, in assignments: [ChannelAssignment],
                               limit: Int = ChannelRules.defaultChannelLimit) -> [ChannelChoice] {
        let width = channelCount >= 2 ? 2 : 1
        guard limit >= width else { return [] }
        return (1...(limit - width + 1)).map { first in
            let channels = Array(first..<(first + width))
            let others = assignments.filter { $0.file != file && !Set($0.channels).isDisjoint(with: channels) }
            return ChannelChoice(channels: channels, takenBy: others.map(\.file))
        }
    }

    /// Each channel that more than one file plays on, with those files in the mapping's order.
    public static func collisions(_ assignments: [ChannelAssignment]) -> [Int: [String]] {
        var files: [Int: [String]] = [:]
        for assignment in assignments {
            for channel in assignment.channels { files[channel, default: []].append(assignment.file) }
        }
        return files.filter { $0.value.count > 1 }
    }
}
