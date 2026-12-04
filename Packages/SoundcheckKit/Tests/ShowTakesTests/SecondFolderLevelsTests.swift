import Destinations
import Foundation
import Shows
import TakeFile
import Testing

@testable import ShowTakes

/// One Take of the fixture Show on both Destinations, as ShowRecorder leaves them: the Device's under Documents/Shows,
/// the Drive's Show folder right in the Drive folder. Each folder the operator could pick is named.
private struct TwoCopies {
    let documents: URL, shows: URL, deviceShow: URL, deviceTake: URL
    let drive: URL, driveShow: URL, driveTake: URL

    /// `gaps` says which Copies have a Gap over 1000..<2000; the other one is whole.
    init(take: Int = 1, gaps on: Set<DestinationKind>, deviceStandIns: Bool = false) throws {
        documents = try FixtureShow.folder().appending(path: "Documents", directoryHint: .isDirectory)
        shows = documents.appending(path: "Shows", directoryHint: .isDirectory)
        drive = try FixtureShow.folder()
        let gaps: [TakeMetadata.Gap] = DestinationKind.allCases.filter(on.contains).map { .init(copy: $0, start: 1_000, end: 2_000) }
        let stems: [FixtureShow.Stem] = [.init(usbChannel: 1, levels: [0.5])]
        deviceTake = try FixtureShow.writeTake(in: shows, take: take, stems: stems, gaps: gaps)
        driveTake = try FixtureShow.writeTake(in: drive, take: take, stems: stems, gaps: gaps)
        deviceShow = deviceTake.deletingLastPathComponent()
        driveShow = driveTake.deletingLastPathComponent()
        if deviceStandIns {
            var metadata = try TakeMetadata.read(fromTakeFolder: deviceTake)
            metadata.standIns = [.init(start: 0, end: 100)]
            try metadata.write(to: deviceTake)
        }
    }

    /// Every level of the Device copy the picker can stop at, by name.
    var deviceLevels: [String: URL] { ["ShowRecorder's folder": documents, "Shows folder": shows, "one Show": deviceShow, "one Take": deviceTake] }
    var driveLevels: [String: URL] { ["Drive folder": drive, "one Show": driveShow, "one Take": driveTake] }
}

private let deviceLevelNames = ["ShowRecorder's folder", "Shows folder", "one Show", "one Take"]
private let driveLevelNames = ["Drive folder", "one Show", "one Take"]

/// Whether `url` is inside `folder`, however each is spelled.
private func isInside(_ url: URL, _ folder: URL) -> Bool {
    url.resolvingSymlinksInPath().path.hasPrefix(folder.resolvingSymlinksInPath().path)
}

/// The second folder takes any level the first does (#143): ShowRecorder's folder, its Shows folder, a Drive folder,
/// one Show or one Take. The other Copy is matched by the Show's name and the Take's number, reading only inside the
/// folder picked.
@Suite("The second folder at any level (#143, #46)")
struct SecondFolderLevelsTests {
    @Test("A picked Show or Take is offered the second folder, for the Copy it isn't")
    func offeredForAShowOrTake() throws {
        let copies = try TwoCopies(gaps: [])
        #expect(ShowRecorderFolder(picked: copies.deviceShow).missingCopy == .drive)
        #expect(ShowRecorderFolder(picked: copies.deviceTake).missingCopy == .drive)
        #expect(ShowRecorderFolder(picked: copies.driveShow).missingCopy == .device)
        #expect(ShowRecorderFolder(picked: copies.driveTake).missingCopy == .device)
        #expect(ShowRecorderFolder(picked: copies.deviceTake, other: copies.driveTake).missingCopy == nil, "both are here now")
    }

    @Test("Device Gaps, Drive copy whole in the second folder: the Drive copy plays, at every level of both folders",
          arguments: deviceLevelNames, driveLevelNames)
    func driveCopyFromAnyLevel(first: String, second: String) throws {
        let copies = try TwoCopies(gaps: [.device])
        let folder = ShowRecorderFolder(picked: copies.deviceLevels[first]!, other: copies.driveLevels[second]!)
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        let takes = folder.takes(ofShow: FixtureShow.name)
        #expect(takes.map(\.contents.metadata.take) == [1])
        let take = try #require(takes.first)
        #expect(take.contents.copy == .drive)
        #expect(isInside(take.contents.folder, copies.driveTake))
        #expect(take.otherCopyHere)
        #expect(take.gapNote == nil)
    }

    @Test("Drive Gaps, Device copy whole in the second folder: the Device copy plays, at every level of both folders",
          arguments: driveLevelNames, deviceLevelNames)
    func deviceCopyFromAnyLevel(first: String, second: String) throws {
        let copies = try TwoCopies(gaps: [.drive])
        let folder = ShowRecorderFolder(picked: copies.driveLevels[first]!, other: copies.deviceLevels[second]!)
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        let take = try #require(folder.takes(ofShow: FixtureShow.name).first)
        #expect(take.contents.copy == .device)
        #expect(isInside(take.contents.folder, copies.deviceTake))
        #expect(take.otherCopyHere)
        #expect(take.gapNote == nil)
    }

    @Test("Gaps on both copies: the Device copy plays and the note says both have Gaps, at every level",
          arguments: deviceLevelNames, driveLevelNames)
    func gapsOnBoth(first: String, second: String) throws {
        let copies = try TwoCopies(gaps: [.device, .drive])
        let folder = ShowRecorderFolder(picked: copies.deviceLevels[first]!, other: copies.driveLevels[second]!)
        let take = try #require(folder.takes(ofShow: FixtureShow.name).first)
        #expect(take.contents.copy == .device)
        #expect(take.gapNote == "Both copies have Gaps: 0:00–0:01 plays as silence.")
    }

    @Test("A Device Take recorded Drive only holds stand-ins: with the Drive in the second folder, the Drive copy plays",
          arguments: ["one Show", "one Take"], driveLevelNames)
    func driveOnlyTake(first: String, second: String) throws {
        let copies = try TwoCopies(gaps: [], deviceStandIns: true)
        let folder = ShowRecorderFolder(picked: copies.deviceLevels[first]!, other: copies.driveLevels[second]!)
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        #expect(folder.aloneTakes()?.map(\.contents.copy) == [.drive])
        #expect(folder.emptyNote(named: "Take 01", hasStems: false) == nil)
    }

    @Test("The folder above the second folder is never listed: the app has no access to it",
          arguments: deviceLevelNames, ["one Show", "one Take"])
    func parentOfTheSecondFolderIsNotRead(first: String, second: String) throws {
        let copies = try TwoCopies(gaps: [.device])
        let other = copies.driveLevels[second]!
        // The nearest thing to the picker's security scope: the folder above can be passed through, not listed.
        let above = other.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o111], ofItemAtPath: above.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: above.path) }
        let take = try #require(ShowRecorderFolder(picked: copies.deviceLevels[first]!, other: other).takes(ofShow: FixtureShow.name).first)
        #expect(take.contents.copy == .drive)
    }

    @Test("A second folder that is another Show, or another Take, adds nothing: the first folder plays as it would alone",
          arguments: deviceLevelNames)
    func noMatch(first: String) throws {
        let copies = try TwoCopies(gaps: [.device])
        let elsewhere = try FixtureShow.folder()
        // Another Show, with the same Take number.
        let otherShow = elsewhere.appending(path: "2026-11-30 Rehearsal", directoryHint: .isDirectory)
        let otherShowTake = otherShow.appending(path: "Take 01", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: otherShowTake, withIntermediateDirectories: true)
        var metadata = try TakeMetadata.read(fromTakeFolder: copies.driveTake)
        metadata.show = "2026-11-30 Rehearsal"
        try metadata.write(to: otherShowTake)
        // Another Take of the same Show.
        let otherTake = try FixtureShow.writeTake(in: elsewhere, take: 2, stems: [.init(usbChannel: 1, levels: [0.25])])

        for other in [otherShow, otherShowTake] {
            let take = try #require(ShowRecorderFolder(picked: copies.deviceLevels[first]!, other: other).takes(ofShow: FixtureShow.name).first)
            #expect(take.contents.copy == .device)
            #expect(!take.otherCopyHere)
            #expect(take.gapNote == "The Device copy has Gaps and its Drive copy isn't here: 0:00–0:01 plays as silence.")
        }
        let takes = ShowRecorderFolder(picked: copies.deviceLevels[first]!, other: otherTake).takes(ofShow: FixtureShow.name)
        // A picked Take stays that one Take; a Show also lists the Take only the second folder has.
        #expect(takes.map(\.contents.metadata.take) == (first == "one Take" ? [1] : [1, 2]))
        #expect(takes.first?.contents.copy == .device)
        #expect(takes.first?.otherCopyHere == false)
    }

    @Test("A Show folder renamed on the Drive still matches, by the Show its Takes name")
    func renamedShowFolder() throws {
        let copies = try TwoCopies(gaps: [.device])
        let renamed = copies.drive.appending(path: "Soundcheck copy", directoryHint: .isDirectory)
        try FileManager.default.moveItem(at: copies.driveShow, to: renamed)
        let take = try #require(ShowRecorderFolder(picked: copies.shows, other: renamed).takes(ofShow: FixtureShow.name).first)
        #expect(take.contents.copy == .drive)
    }

    @Test("A folder of Stems from a DAW is still offered no second folder, and one remembered from before is left unread")
    func neverForStems() throws {
        let copies = try TwoCopies(gaps: [])
        let daw = try FixtureShow.folder()
        try Data("x".utf8).write(to: daw.appending(path: "Kick.wav"))
        #expect(ShowRecorderFolder(picked: daw).missingCopy == nil)
        #expect(ShowRecorderFolder(picked: daw, other: copies.driveTake) == ShowRecorderFolder(picked: daw))
    }
}

#if canImport(AVFAudio)
@Suite("The second folder at any level plays (#143, #46)")
struct SecondFolderLevelsPlaybackTests {
    @Test("One Take picked from the Device with Gaps, its Drive copy picked as one Take: the Drive copy plays")
    func takeAndTake() throws {
        let documents = try FixtureShow.folder().appending(path: "Documents", directoryHint: .isDirectory)
        let drive = try FixtureShow.folder()
        let gap = 1_000..<2_000
        let gaps: [TakeMetadata.Gap] = [.init(copy: .device, start: gap.lowerBound, end: gap.upperBound)]
        let deviceTake = try FixtureShow.writeTake(in: documents.appending(path: "Shows"), stems: [.init(usbChannel: 1, levels: [0.5])],
                                                   silent: [gap], gaps: gaps)
        let driveTake = try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.25])], gaps: gaps)
        let played = try play(ShowRecorderFolder(picked: deviceTake, other: driveTake))
        #expect(played.out[0].allSatisfy { $0 == 0.25 }, "the Drive copy, from the second folder")
        #expect(played.status == "2 outputs at 48 kHz.")
    }
}
#endif
