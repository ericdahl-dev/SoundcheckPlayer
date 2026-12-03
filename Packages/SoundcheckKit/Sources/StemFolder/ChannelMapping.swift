import Foundation

/// What the mapping needs to know about one audio file.
public struct StemFileFormat: Equatable, Sendable {
    public var channelCount: Int
    public var sampleRate: Double

    public init(channelCount: Int, sampleRate: Double) {
        self.channelCount = channelCount
        self.sampleRate = sampleRate
    }
}

/// Reads a file's format: Apple's file reader in the app, a fake in tests. Nil when the file can't be opened.
public protocol StemProbe: Sendable {
    func format(of file: URL) -> StemFileFormat?
}

/// The operator's channels for a folder's files, by file name; no channels means the file doesn't play.
public protocol MappingStore: Sendable {
    func overrides(for folder: URL) -> [String: [Int]]
    func save(_ overrides: [String: [Int]], for folder: URL) throws
}

/// Where each file in a Folder of Stems, or each Stem of a Take, plays.
public struct StemMapping: Equatable, Sendable {
    public var folder: URL
    public var assignments: [ChannelAssignment]
    /// Channels past the interface's outputs, or past 32 with no interface: they won't play.
    public var channelsPastOutputs: [Int]

    public init(folder: URL, assignments: [ChannelAssignment], channelsPastOutputs: [Int] = []) {
        self.folder = folder
        self.assignments = assignments
        self.channelsPastOutputs = channelsPastOutputs
    }

    /// What playback needs: each file that plays, with its channels, in channel order.
    public var stems: [(file: URL, channels: [Int])] {
        assignments.filter { !$0.channels.isEmpty }
            .sorted { $0.channels[0] < $1.channels[0] }
            .map { (folder.appendingPathComponent($0.file), $0.channels) }
    }
}

/// A Folder of Stems' channels (#23, #33): the automatic rules, then what the operator saved. Works with no
/// interface or mixer, so a mapping can be prepped at home.
public struct ChannelMapping: Sendable {
    let probe: any StemProbe
    let store: any MappingStore

    public init(probe: any StemProbe, store: any MappingStore) {
        self.probe = probe
        self.store = store
    }

    /// A Folder of Stems: `ChannelRules.automatic` on each file's channel count (mono when it can't be opened), then
    /// the saved channels.
    public func load(_ folder: URL, files: [URL], outputCount: Int? = nil) -> StemMapping {
        let infos = files.map {
            StemFileInfo(name: $0.lastPathComponent, channelCount: probe.format(of: $0)?.channelCount ?? 1)
        }
        return mapping(folder, ChannelRules.automatic(infos), outputCount)
    }

    /// A Take's Stems: their USB Channels, then the saved channels. ShowRecorder's `Take.json` is never written.
    public func load(_ folder: URL, stems: [(file: URL, channels: [Int])], outputCount: Int? = nil) -> StemMapping {
        mapping(folder, stems.map { ChannelAssignment(file: $0.file.lastPathComponent, channels: $0.channels) }, outputCount)
    }

    /// Puts `file` on `channels`; none leaves it unassigned, so it doesn't play.
    public func save(channels: [Int], for file: String, in folder: URL) throws {
        var overrides = store.overrides(for: folder)
        overrides[file] = channels
        try store.save(overrides, for: folder)
    }

    public func resetToAutomatic(_ folder: URL) throws {
        try store.save([:], for: folder)
    }

    private func mapping(_ folder: URL, _ automatic: [ChannelAssignment], _ outputCount: Int?) -> StemMapping {
        let overrides = store.overrides(for: folder)
        let assignments = automatic.map { assignment in
            overrides[assignment.file].map { ChannelAssignment(file: assignment.file, channels: $0) } ?? assignment
        }
        let limit = outputCount ?? ChannelRules.defaultChannelLimit
        return StemMapping(folder: folder, assignments: assignments,
                           channelsPastOutputs: assignments.flatMap(\.channels).filter { $0 > limit }.sorted())
    }
}

/// The app's store: the overrides in the app, and as `SoundcheckPlayer.json` in the folder so they follow it to
/// another device (ADR 0001). The folder's file wins when it can be read.
public struct SavedMappingStore: MappingStore, @unchecked Sendable {
    public static let fileName = "SoundcheckPlayer.json"

    private struct File: Codable {
        var version = 1
        var channels: [String: [Int]]
    }

    let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func overrides(for folder: URL) -> [String: [Int]] {
        let data = (try? Data(contentsOf: folder.appendingPathComponent(Self.fileName))) ?? defaults.data(forKey: key(folder))
        guard let data, let file = try? JSONDecoder().decode(File.self, from: data), file.version == 1 else { return [:] }
        return file.channels
    }

    public func save(_ overrides: [String: [Int]], for folder: URL) throws {
        let data = try JSONEncoder().encode(File(channels: overrides))
        defaults.set(data, forKey: key(folder))
        try data.write(to: folder.appendingPathComponent(Self.fileName), options: .atomic)
    }

    private func key(_ folder: URL) -> String { "channelMapping:" + folder.standardizedFileURL.path }
}
