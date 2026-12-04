import Destinations
import Foundation
import Shows
import TakeFile
import Testing

@testable import ShowTakes

/// ShowRecorder's Device folder as the picker shows it: On My iPhone › ShowRecorder is the app's Documents folder, with
/// its Shows in "Shows".
private func deviceShows() throws -> URL {
    try FixtureShow.folder().appending(path: "Documents", directoryHint: .isDirectory).appending(path: "Shows", directoryHint: .isDirectory)
}

private func showFolder(in shows: URL) -> URL { shows.appending(path: FixtureShow.name, directoryHint: .isDirectory) }

private let oneStem: [FixtureShow.Stem] = [.init(usbChannel: 1, levels: [0.5])]

/// The operator went one or two folders too deep in the picker and chose one Show's folder, or one Take's (#143). The
/// app is given only that folder, so nothing may be read from the folder above it.
@Suite("A picked Show or Take opens (#143)")
struct DeepPickTests {
    @Test("One Show's folder lists that Show, with its Takes in order")
    func pickedShow() throws {
        let shows = try deviceShows()
        try FixtureShow.writeTake(in: shows, take: 2, stems: oneStem)
        try FixtureShow.writeTake(in: shows, take: 1, stems: oneStem)
        let folder = ShowRecorderFolder(picked: showFolder(in: shows))
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        #expect(folder.shows().first?.takeCount == 2)
        let takes = folder.takes(ofShow: FixtureShow.name)
        #expect(takes.map(\.contents.metadata.take) == [1, 2])
        #expect(takes.map(\.contents.stems.count) == [1, 1])
        #expect(folder.aloneTakes()?.map(\.contents.metadata.take) == [1, 2])
    }

    @Test("One Take's folder lists its Show, named from Take.json, with that one Take")
    func pickedTake() throws {
        let shows = try deviceShows()
        try FixtureShow.writeTake(in: shows, take: 1, stems: oneStem)
        let picked = try FixtureShow.writeTake(in: shows, take: 2, stems: oneStem, frames: FixtureShow.rate)
        let folder = ShowRecorderFolder(picked: picked)
        let show = try #require(folder.shows().first)
        #expect(folder.shows().count == 1)
        #expect(show.name == FixtureShow.name)
        #expect(show.takeCount == 1)
        #expect(show.duration == 1)
        let takes = folder.takes(ofShow: show.name)
        #expect(takes.map(\.contents.metadata.take) == [2], "only the Take picked, not the one beside it")
        #expect(takes.first?.contents.folder == picked)
        #expect(takes.first?.contents.stems.map(\.name) == ["Source 1"])
        #expect(folder.aloneTakes() == takes)
    }

    @Test("Which Copy a picked Show or Take is comes from where it is: under ShowRecorder's Shows folder, or on the Drive")
    func whichCopy() throws {
        let shows = try deviceShows()
        let deviceTake = try FixtureShow.writeTake(in: shows, stems: oneStem)
        let drive = try FixtureShow.folder()
        let gap: [TakeMetadata.Gap] = [.init(copy: .drive, start: 1_000, end: 2_000)]
        let driveTake = try FixtureShow.writeTake(in: drive, stems: oneStem, gaps: gap)

        #expect(ShowRecorderFolder(picked: showFolder(in: shows)).aloneTakes()?.map(\.contents.copy) == [.device])
        #expect(ShowRecorderFolder(picked: deviceTake).aloneTakes()?.map(\.contents.copy) == [.device])
        for picked in [showFolder(in: drive), driveTake] {
            let take = try #require(ShowRecorderFolder(picked: picked).aloneTakes()?.first)
            #expect(take.contents.copy == .drive)
            #expect(take.contents.outcome == .hasGaps)
            #expect(take.gapNote == "The Drive copy has Gaps and its Device copy isn't here: 0:00–0:01 plays as silence.")
        }
    }

    @Test("The folder above the pick is never listed: the app has no access to it",
          arguments: [false, true])
    func parentIsNotRead(pickingTake: Bool) throws {
        let shows = try deviceShows()
        let take = try FixtureShow.writeTake(in: shows, stems: oneStem)
        let picked = pickingTake ? take : showFolder(in: shows)
        // The nearest thing to the picker's security scope: the folder above can be passed through, not listed.
        let above = picked.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o111], ofItemAtPath: above.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: above.path) }
        let folder = ShowRecorderFolder(picked: picked)
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        #expect(folder.takes(ofShow: FixtureShow.name).map(\.contents.metadata.take) == [1])
    }

    @Test("A picked Show or Take is offered no second folder, and one remembered from before is left unread")
    func noSecondFolder() throws {
        let shows = try deviceShows()
        let take = try FixtureShow.writeTake(in: shows, stems: oneStem)
        let drive = try FixtureShow.folder()
        try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.25])])
        for picked in [showFolder(in: shows), take] {
            #expect(ShowRecorderFolder(picked: picked).missingCopy == nil)
            #expect(ShowRecorderFolder(picked: picked, other: drive) == ShowRecorderFolder(picked: picked))
        }
    }

    @Test("The folders that already opened read as before, and are not a picked Show or Take")
    func otherLevelsUnchanged() throws {
        let shows = try deviceShows()
        try FixtureShow.writeTake(in: shows, stems: oneStem)
        let drive = try FixtureShow.folder()
        try FixtureShow.writeTake(in: drive, stems: oneStem)
        let empty = try FixtureShow.folder()
        for picked in [shows.deletingLastPathComponent(), shows, drive, empty] {
            let folder = ShowRecorderFolder(picked: picked)
            #expect(folder.alone == nil)
            #expect(folder.aloneTakes() == nil)
        }
        #expect(ShowRecorderFolder(picked: shows).device == shows)
        #expect(ShowRecorderFolder(picked: drive).drive == drive)
    }

    @Test("A DAW's folder of \"Take 1\", \"Take 2\" folders is not a Show: it has no Show.json and no Take.json")
    func dawTakesAreNotAShow() throws {
        let song = try FixtureShow.folder()
        for name in ["Take 1", "Take 2"] {
            let take = song.appending(path: name, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: take, withIntermediateDirectories: true)
            try Data("x".utf8).write(to: take.appending(path: "Kick.wav"))
        }
        let folder = ShowRecorderFolder(picked: song)
        #expect(folder.alone == nil)
        #expect(folder.shows().isEmpty)
    }
}

@Suite("A picked Show or Take with nothing to play (#143)")
struct DeepPickEdgeTests {
    @Test("A Show with no Takes yet lists the Show, and the note says it has no Takes")
    func showWithNoTakes() throws {
        let show = showFolder(in: try deviceShows())
        try FileManager.default.createDirectory(at: show, withIntermediateDirectories: true)
        try ShowFile(name: FixtureShow.name, startedAt: Date(timeIntervalSince1970: 0)).write(to: show)
        let folder = ShowRecorderFolder(picked: show)
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        #expect(folder.aloneTakes() == [])
        #expect(folder.emptyNote(named: FixtureShow.name, hasStems: false) == "No Takes in 2026-12-02 Soundcheck.")
    }

    @Test("A Take whose Take.json can't be read lists nothing, and the note says why")
    func brokenTakeFile() throws {
        let take = try FixtureShow.writeTake(in: try deviceShows(), stems: oneStem)
        try Data("{ not json".utf8).write(to: take.appending(path: TakeMetadata.fileName))
        let folder = ShowRecorderFolder(picked: take)
        #expect(folder.shows().isEmpty)
        #expect(folder.takes(ofShow: FixtureShow.name).isEmpty)
        #expect(folder.aloneTakes() == [])
        #expect(folder.emptyNote(named: "Take 01", hasStems: false) == "Take 01 is a ShowRecorder Take, but its Take.json can't be read.")
    }

    @Test("A Take with no audio files still lists, with no Stems, as it does from the Shows folder")
    func takeWithNoAudio() throws {
        let shows = try deviceShows()
        let take = try FixtureShow.writeTake(in: shows, stems: oneStem)
        try FileManager.default.removeItem(at: take.appending(path: "01 Source 1.wav"))
        let alone = try #require(ShowRecorderFolder(picked: take).aloneTakes())
        #expect(alone.map(\.contents.stems.count) == [0])
        // Compared by what they hold: the same folder is spelled differently when it comes from a listing.
        let listed = ShowRecorderFolder(picked: shows).takes(ofShow: FixtureShow.name)
        #expect(alone.map(\.contents.metadata) == listed.map(\.contents.metadata))
        #expect(alone.map(\.contents.stems) == listed.map(\.contents.stems))
        #expect(ShowRecorderFolder(picked: take).emptyNote(named: "Take 01", hasStems: false) == nil)
    }

    @Test("A Device Take recorded Drive only holds stand-ins, not a Copy: it lists nothing and the note points to the Drive")
    func driveOnlyDeviceTake() throws {
        let take = try FixtureShow.writeTake(in: try deviceShows(), stems: oneStem)
        var metadata = try TakeMetadata.read(fromTakeFolder: take)
        metadata.standIns = [.init(start: 0, end: 100)]
        try metadata.write(to: take)
        let folder = ShowRecorderFolder(picked: take)
        #expect(folder.shows().isEmpty)
        #expect(folder.aloneTakes() == [])
        #expect(folder.emptyNote(named: "Take 01", hasStems: false)
            == "Take 01 was recorded Drive only, so its Stems are on the Drive. Choose the Take there.")
    }

    @Test("A folder that is both a Take and a Show reads as the Take, and nothing crashes")
    func bothTakeAndShow() throws {
        let shows = try deviceShows()
        let take = try FixtureShow.writeTake(in: shows, take: 3, stems: oneStem)
        try ShowFile(name: "Odd", startedAt: Date(timeIntervalSince1970: 0)).write(to: take)
        try FixtureShow.writeTake(in: take.deletingLastPathComponent().deletingLastPathComponent(), take: 4, stems: oneStem)
        let inner = take.appending(path: "Take 04", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: inner, withIntermediateDirectories: true)
        try TakeMetadata.read(fromTakeFolder: take.deletingLastPathComponent().appending(path: "Take 04")).write(to: inner)
        let folder = ShowRecorderFolder(picked: take)
        #expect(folder.aloneTakes()?.map(\.contents.metadata.take) == [3])
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
    }

    @Test("A folder with nothing to play says so for Stems and Shows alike", arguments: [false, true])
    func nothingToPlay(showRecorderWithNoShows: Bool) throws {
        var picked = try FixtureShow.folder()
        if showRecorderWithNoShows {  // ShowRecorder's own folder before the first Show
            picked = picked.appending(path: "Documents", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: picked.appending(path: "Shows"), withIntermediateDirectories: true)
        }
        #expect(ShowRecorderFolder(picked: picked).emptyNote(named: "Gig", hasStems: false)
            == "No Stems or Shows in Gig. Choose your folder of Stems, or ShowRecorder's folder.")
        #expect(ShowRecorderFolder(picked: picked).emptyNote(named: "Gig", hasStems: true) == nil)
    }

    @Test("A folder with something to play has no note")
    func somethingToPlay() throws {
        let shows = try deviceShows()
        let take = try FixtureShow.writeTake(in: shows, stems: oneStem)
        for picked in [shows.deletingLastPathComponent(), shows, showFolder(in: shows), take] {
            #expect(ShowRecorderFolder(picked: picked).emptyNote(named: "Gig", hasStems: false) == nil)
        }
    }
}

#if canImport(AVFAudio)
@Suite("A picked Show or Take plays (#143)")
struct DeepPickPlaybackTests {
    @Test("The Take plays from the picked folder, whichever level was picked", arguments: [false, true])
    func plays(pickingTake: Bool) throws {
        let shows = try deviceShows()
        let take = try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 2, levels: [0.25])])
        let played = try play(ShowRecorderFolder(picked: pickingTake ? take : showFolder(in: shows)))
        #expect(played.out[0].allSatisfy { $0 == 0 })
        #expect(played.out[1].allSatisfy { $0 == 0.25 })
        #expect(played.status == "2 outputs at 48 kHz.")
    }
}
#endif
