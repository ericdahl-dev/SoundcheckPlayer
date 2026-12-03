/// One audio file in a folder of Stems: its name and whether it is mono or a stereo pair.
public struct StemFileInfo: Equatable, Sendable {
    public var name: String
    public var channelCount: Int

    public init(name: String, channelCount: Int) {
        self.name = name
        self.channelCount = channelCount
    }
}

/// Where one file plays: its channels from 1 (two for a stereo file, left then right), or none when it doesn't play.
public struct ChannelAssignment: Equatable, Sendable {
    public enum Note: Equatable, Sendable {
        /// Another file already had this number, so this one went to the lowest free channel.
        case numberTaken(Int)
        /// A stereo file numbered here, but the next channel was taken or past the end.
        case pairDidNotFit(Int)
        /// Every channel was taken.
        case noFreeChannel
    }

    public var file: String
    public var channels: [Int]
    public var note: Note?

    public init(file: String, channels: [Int], note: Note? = nil) {
        self.file = file
        self.channels = channels
        self.note = note
    }
}

/// The automatic channel rules for a folder of Stems (#23, Eric: "Number, then edit"). The operator can change any of
/// what they give; these only make the first guess, with no device or mixer needed.
///
/// 1. A file whose name starts with a track number (1 to the last channel) asks for that channel. The first such file
///    in natural order gets it; another with the same number is moved (`numberTaken`).
/// 2. A stereo file also needs the next channel. If another file asked for it, or it is past the end, the file is
///    moved (`pairDidNotFit`).
/// 3. Moved and unnumbered files then fill the lowest free channels, in natural order. A stereo one takes the lowest
///    free odd-even pair (1-2, 3-4…), as mixers link channels.
/// 4. A file with nowhere to go doesn't play (`noFreeChannel`).
///
/// When a numbered stereo file's next channel is another file's number, the numbers are track numbers, not channels
/// (#62): numbered files then take the next free channel, or two for stereo, in number order from channel 1.
public enum ChannelRules {
    /// Channels available when no interface is connected: enough for an X32.
    public static let defaultChannelLimit = 32

    /// The track number a file name starts with, when it is a channel (1 to `limit`).
    public static func leadingNumber(_ name: String, limit: Int = defaultChannelLimit) -> Int? {
        let digits = name.drop { $0 == " " }.prefix { $0.isASCII && $0.isNumber }
        guard !digits.isEmpty, digits.count <= 4, let number = Int(digits), (1...limit).contains(number) else { return nil }
        return number
    }

    /// File names in natural order: "2 Snare" before "10 Vox", letters compared without case.
    public static func naturalOrder(_ a: String, _ b: String) -> Bool {
        let (x, y) = (tokens(a), tokens(b))
        for (p, q) in zip(x, y) where p != q {
            switch (p, q) {
            case (.number(let m), .number(let n)): if m != n { return m < n }
            case (.number, .text): return true
            case (.text, .number): return false
            case (.text(let s), .text(let t)): if s != t { return s < t }
            }
        }
        return x.count != y.count ? x.count < y.count : a < b
    }

    private enum Token: Equatable {
        case number(Int)
        case text(String)
    }

    private static func tokens(_ name: String) -> [Token] {
        var out: [Token] = []
        var current = ""
        var inNumber = false
        func flush() {
            guard !current.isEmpty else { return }
            // A digit run too long for Int compares as text, never traps.
            out.append(inNumber ? (Int(current).map(Token.number) ?? .text(current)) : .text(current.lowercased()))
            current = ""
        }
        for character in name {
            let digit = character.isASCII && character.isNumber
            if digit != inNumber { flush(); inNumber = digit }
            current.append(character)
        }
        flush()
        return out
    }

    /// Each file's channels, in natural name order.
    public static func automatic(_ files: [StemFileInfo], channelLimit: Int = defaultChannelLimit) -> [ChannelAssignment] {
        let sorted = files.sorted { naturalOrder($0.name, $1.name) }
        var result = sorted.map { ChannelAssignment(file: $0.name, channels: []) }
        var taken = Set<Int>()
        var placed = Set<Int>()  // indexes of files settled by their number
        let numbered = sorted.indices.compactMap { index in leadingNumber(sorted[index].name, limit: channelLimit).map { (index, $0) } }
        let numbers = Set(numbered.map(\.1))
        let trackOrder = numbered.contains { sorted[$0.0].channelCount >= 2 && numbers.contains($0.1 + 1) }

        // 1. Numbered files ask for their number; the first in natural order gets it.
        var asked: [Int: Int] = [:]  // channel → index
        for (index, file) in sorted.enumerated() where !trackOrder {
            guard let number = leadingNumber(file.name, limit: channelLimit) else { continue }
            if asked[number] == nil {
                asked[number] = index
            } else {
                result[index].note = .numberTaken(number)
            }
        }
        taken = Set(asked.keys)
        // 2. Stereo files need the next channel too.
        for (number, index) in asked.sorted(by: { $0.key < $1.key }) {
            if sorted[index].channelCount >= 2 {
                let next = number + 1
                guard next <= channelLimit, !taken.contains(next) else {
                    taken.remove(number)
                    result[index].note = .pairDidNotFit(number)
                    continue
                }
                taken.insert(next)
                result[index].channels = [number, next]
            } else {
                result[index].channels = [number]
            }
            placed.insert(index)
        }
        // Track numbers: numbered files one after another, in number order.
        var next = 1
        for (index, _) in numbered.sorted(by: { ($0.1, $0.0) < ($1.1, $1.0) }) where trackOrder {
            let channels = Array(next...next + (sorted[index].channelCount >= 2 ? 1 : 0))
            guard channels[channels.count - 1] <= channelLimit else { continue }
            result[index].channels = channels
            taken.formUnion(channels)
            placed.insert(index)
            next += channels.count
        }
        // 3. Everything else fills the lowest free channels, in natural order.
        for (index, file) in sorted.enumerated() where !placed.contains(index) {
            if file.channelCount >= 2 {
                if let first = stride(from: 1, to: channelLimit, by: 2).first(where: { !taken.contains($0) && !taken.contains($0 + 1) }) {
                    result[index].channels = [first, first + 1]
                    taken.formUnion([first, first + 1])
                    continue
                }
            } else if let free = (1...max(channelLimit, 1)).first(where: { !taken.contains($0) }), free <= channelLimit {
                result[index].channels = [free]
                taken.insert(free)
                continue
            }
            // 4. Nowhere to go.
            result[index].note = .noFreeChannel
        }
        return result
    }
}
