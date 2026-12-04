import Foundation
import Testing

@testable import StemFolder

/// A fresh folder in the temporary directory with `files` (paths, "a/b.wav" makes folder a), each a few bytes.
private func folder(_ files: [String]) throws -> URL {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("scan-\(UUID().uuidString)", isDirectory: true)
    for path in files {
        let url = root.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: url)
    }
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    return root
}

@Suite("Finding folders of Stems (#23)")
struct StemFolderScanTests {
    @Test("Audio files are the formats Apple's reader opens, in any case",
          arguments: ["a.wav", "a.WAV", "a.aif", "a.aiff", "a.caf", "a.m4a", "a.flac", "a.mp3", "a.aac", "a.bwf"])
    func audio(name: String) {
        #expect(StemFolderScan.isAudio(URL(fileURLWithPath: "/x/\(name)")))
    }

    @Test("Other files are not audio", arguments: ["Take.json", "notes.txt", "song.rpp", "cover.jpg", "wav", ".wav"])
    func notAudio(name: String) {
        #expect(!StemFolderScan.isAudio(URL(fileURLWithPath: "/x/\(name)")))
    }

    @Test("A folder's audio files come in natural order, without hidden or other files")
    func audioFiles() throws {
        let root = try folder(["10 Vox.wav", "2 Snare.flac", "1 Kick.wav", "._1 Kick.wav", "notes.txt", "Sub/3 Bass.wav"])
        #expect(StemFolderScan.audioFiles(in: root).map(\.lastPathComponent) == ["1 Kick.wav", "2 Snare.flac", "10 Vox.wav"])
    }

    @Test("A picked DAW export is itself a folder of Stems")
    func pickedFolderItself() throws {
        let root = try folder(["01 Kick.wav", "02 Snare.wav"])
        let found = StemFolderScan.stemFolders(in: root)
        #expect(found.map(\.name) == [root.lastPathComponent])
        #expect(found.first?.files.count == 2)
    }

    @Test("Folders of Stems inside the picked folder are listed in natural order; empty ones aren't")
    func subfolders() throws {
        let root = try folder(["Song 10/Kick.wav", "Song 2/Kick.wav", "Song 2/Vox.m4a", "Artwork/cover.jpg"])
        #expect(StemFolderScan.stemFolders(in: root).map(\.name) == ["Song 2", "Song 10"])
    }

    @Test("ShowRecorder's Shows, Takes and Shows folder are left to ShowList")
    func leavesShowRecorderAlone() throws {
        let root = try folder([
            "2026-12-02 Show/Take 1/Take.json", "2026-12-02 Show/Take 1/01 Kick.wav",  // a Show on the Drive
            "Shows/2026-11-30 Show/Take 1/Take.json", "Shows/2026-11-30 Show/Take 1/01 Kick.wav",  // the Device's Shows
            "Take 3/Take.json", "Take 3/01 Kick.wav",  // a Take folder on its own
            "Rehearsal/01 Kick.wav",  // a DAW export beside them
        ])
        #expect(StemFolderScan.stemFolders(in: root).map(\.name) == ["Rehearsal"])
    }

    @Test("A picked Take or Show is ShowRecorder's all the way down: no folder in it lists as Stems (#143)")
    func pickedTakeOrShow() throws {
        let take = try folder(["Take.json", "01 Kick.wav", "Stand-in 0/01 Kick.wav"])
        #expect(StemFolderScan.stemFolders(in: take).isEmpty)
        let show = try folder(["Show.json", "Take 01/Take.json", "Take 01/01 Kick.wav", "Take 01/Stand-in 0/01 Kick.wav"])
        #expect(StemFolderScan.stemFolders(in: show).isEmpty)
    }

    @Test("A folder with one stereo mix still counts (Eric: a 2-track mix plays)")
    func oneFile() throws {
        let root = try folder(["Board Mix/Mix.wav"])
        #expect(StemFolderScan.stemFolders(in: root).map(\.name) == ["Board Mix"])
    }
}
