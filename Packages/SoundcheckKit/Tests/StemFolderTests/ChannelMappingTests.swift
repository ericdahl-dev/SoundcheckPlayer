import Foundation
import Testing

@testable import StemFolder

/// Channel counts by file name; a file not listed can't be opened.
private struct FakeProbe: StemProbe {
    var counts: [String: Int]
    func format(of file: URL) -> StemFileFormat? {
        counts[file.lastPathComponent].map { StemFileFormat(channelCount: $0, sampleRate: 48_000) }
    }
}

/// Overrides kept in memory, per folder.
private final class MemoryStore: MappingStore, @unchecked Sendable {
    var saved: [URL: [String: [Int]]] = [:]
    func overrides(for folder: URL) -> [String: [Int]] { saved[folder] ?? [:] }
    func save(_ overrides: [String: [Int]], for folder: URL) throws { saved[folder] = overrides }
}

private let folder = URL(fileURLWithPath: "/stems/Gig", isDirectory: true)
private let names = ["01 Kick In.wav", "01 Kick Out.wav", "Keys.wav", "Vox.wav"]
private let files = names.map { folder.appendingPathComponent($0) }
private let probe = FakeProbe(counts: ["01 Kick In.wav": 1, "01 Kick Out.wav": 1, "Keys.wav": 2, "Vox.wav": 1])

@Suite("The channel mapping of a Folder of Stems (#33)")
struct ChannelMappingTests {
    @Test("With nothing saved, load gives exactly the automatic rules")
    func automatic() {
        let mapping = ChannelMapping(probe: probe, store: MemoryStore())
        let expected = ChannelRules.automatic([
            StemFileInfo(name: "01 Kick In.wav", channelCount: 1), StemFileInfo(name: "01 Kick Out.wav", channelCount: 1),
            StemFileInfo(name: "Keys.wav", channelCount: 2), StemFileInfo(name: "Vox.wav", channelCount: 1),
        ])
        #expect(mapping.load(folder, files: files).assignments == expected)
    }

    @Test("A file that can't be opened counts as mono")
    func unreadable() {
        let mapping = ChannelMapping(probe: FakeProbe(counts: [:]), store: MemoryStore())
        #expect(mapping.load(folder, files: [folder.appendingPathComponent("Keys.wav")]).assignments
            == [ChannelAssignment(file: "Keys.wav", channels: [1])])
    }

    @Test("A saved channel wins over the rules and survives a reload; a cleared one doesn't play")
    func overrides() throws {
        let store = MemoryStore()
        try ChannelMapping(probe: probe, store: store).save(channels: [9, 10], for: "Keys.wav", in: folder)
        try ChannelMapping(probe: probe, store: store).save(channels: [], for: "Vox.wav", in: folder)

        let reloaded = ChannelMapping(probe: probe, store: store).load(folder, files: files).assignments
        #expect(reloaded.first { $0.file == "Keys.wav" } == ChannelAssignment(file: "Keys.wav", channels: [9, 10]))
        #expect(reloaded.first { $0.file == "Vox.wav" } == ChannelAssignment(file: "Vox.wav", channels: []))
        #expect(reloaded.first { $0.file == "01 Kick In.wav" } == ChannelAssignment(file: "01 Kick In.wav", channels: [1]))
    }

    @Test("Reset to automatic clears the saved channels")
    func reset() throws {
        let store = MemoryStore()
        let mapping = ChannelMapping(probe: probe, store: store)
        let automatic = mapping.load(folder, files: files)
        try mapping.save(channels: [20], for: "Vox.wav", in: folder)
        try mapping.resetToAutomatic(folder)
        #expect(mapping.load(folder, files: files) == automatic)
    }

    @Test("A Take's Stems start on their USB Channels, then the saved channels")
    func take() throws {
        let take = URL(fileURLWithPath: "/shows/Gig/Take 1", isDirectory: true)
        let kick = take.appendingPathComponent("01 Kick.wav"), keys = take.appendingPathComponent("07 Keys.wav")
        let mapping = ChannelMapping(probe: probe, store: MemoryStore())
        try mapping.save(channels: [3], for: "01 Kick.wav", in: take)
        #expect(mapping.load(take, stems: [(kick, [1]), (keys, [7, 8])]).assignments == [
            ChannelAssignment(file: "01 Kick.wav", channels: [3]),
            ChannelAssignment(file: "07 Keys.wav", channels: [7, 8]),
        ])
    }

    @Test("With no interface the limit is 32; with one, channels past its outputs are listed")
    func outputs() throws {
        let mapping = ChannelMapping(probe: probe, store: MemoryStore())
        try mapping.save(channels: [19, 20], for: "Keys.wav", in: folder)
        #expect(mapping.load(folder, files: files).channelsPastOutputs.isEmpty)
        #expect(mapping.load(folder, files: files, outputCount: 18).channelsPastOutputs == [19, 20])
        try mapping.save(channels: [33], for: "Vox.wav", in: folder)
        #expect(mapping.load(folder, files: files).channelsPastOutputs == [33])
    }

    @Test("Playback gets each assigned file with its channels, in channel order; unassigned files don't play")
    func stems() {
        let mapping = StemMapping(folder: folder, assignments: [
            ChannelAssignment(file: "Extra.wav", channels: [], note: .noFreeChannel),
            ChannelAssignment(file: "Keys.wav", channels: [3, 4]),
            ChannelAssignment(file: "Kick.wav", channels: [1]),
        ])
        #expect(mapping.stems.map(\.file) == [folder.appendingPathComponent("Kick.wav"), folder.appendingPathComponent("Keys.wav")])
        #expect(mapping.stems.map(\.channels) == [[1], [3, 4]])
    }
}

@Suite("Saving the mapping in the app and in SoundcheckPlayer.json (#33)")
struct SavedMappingStoreTests {
    private func gigFolder() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("mapping-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        for name in ["01 Kick.wav", "Take.json", "Gig.RPP"] { try Data(name.utf8).write(to: root.appendingPathComponent(name)) }
        return root
    }

    private func defaults() -> UserDefaults { UserDefaults(suiteName: "mapping-\(UUID().uuidString)")! }

    @Test("A mapping saved on one device is found in the folder on another")
    func anotherDevice() throws {
        let root = try gigFolder()
        try SavedMappingStore(defaults: defaults()).save(["01 Kick.wav": [5]], for: root)
        #expect(SavedMappingStore(defaults: defaults()).overrides(for: root) == ["01 Kick.wav": [5]])
    }

    @Test("The app keeps its own copy when the folder's file is gone")
    func appCopy() throws {
        let root = try gigFolder()
        let store = SavedMappingStore(defaults: defaults())
        try store.save(["01 Kick.wav": [5]], for: root)
        try FileManager.default.removeItem(at: root.appendingPathComponent("SoundcheckPlayer.json"))
        #expect(store.overrides(for: root) == ["01 Kick.wav": [5]])
    }

    @Test("Only SoundcheckPlayer.json is written: small and versioned; the DAW's files and Take.json are untouched")
    func format() throws {
        let root = try gigFolder()
        try SavedMappingStore(defaults: defaults()).save(["01 Kick.wav": [5], "Gtr.wav": []], for: root)
        let names = try FileManager.default.contentsOfDirectory(atPath: root.path).sorted()
        #expect(names == ["01 Kick.wav", "Gig.RPP", "SoundcheckPlayer.json", "Take.json"])
        for name in ["01 Kick.wav", "Take.json", "Gig.RPP"] {
            #expect(try Data(contentsOf: root.appendingPathComponent(name)) == Data(name.utf8))
        }
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: root.appendingPathComponent("SoundcheckPlayer.json")))
        #expect(json as? NSDictionary == ["version": 1, "channels": ["01 Kick.wav": [5], "Gtr.wav": []]] as NSDictionary)
    }
}
