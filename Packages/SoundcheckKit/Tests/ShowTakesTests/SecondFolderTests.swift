#if canImport(AVFAudio)
import Foundation
import TakeFile
import Testing

@testable import ShowTakes

/// ShowRecorder's Device folder as the operator finds it: On My iPhone › ShowRecorder is the app's Documents folder,
/// and its Shows are in "Shows" there.
private func showRecorderDocuments() throws -> (documents: URL, shows: URL) {
    let documents = try FixtureShow.folder().appending(path: "Documents", directoryHint: .isDirectory)
    return (documents, documents.appending(path: "Shows", directoryHint: .isDirectory))
}

@Suite("Optional second folder: the other ShowRecorder Copy (#46)")
struct SecondFolderTests {
    @Test("Choosing ShowRecorder's Shows folder directly reads it as the Device copy")
    func showsFolderIsTheDeviceCopy() throws {
        let (_, shows) = try showRecorderDocuments()
        let rate = FixtureShow.rate
        let gap = rate..<(2 * rate)
        try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 1, levels: [0.5])], frames: 3 * rate, silent: [gap],
                                  gaps: [.init(copy: .device, start: gap.lowerBound, end: gap.upperBound)])
        let played = try play(ShowRecorderFolder(picked: shows), frames: 3 * rate)
        #expect(played.status == "2 outputs at 48 kHz. The Device copy has Gaps and its Drive copy isn't here: 0:01–0:02 plays as silence.")
    }
    @Test("Device Gaps, with a Drive copy without Gaps in the second folder: the Drive copy plays")
    func driveCopyInTheSecondFolder() throws {
        let (documents, shows) = try showRecorderDocuments()
        let drive = try FixtureShow.folder()
        let gap = 1_000..<2_000
        let gaps: [TakeMetadata.Gap] = [.init(copy: .device, start: gap.lowerBound, end: gap.upperBound)]
        try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 1, levels: [0.5])], silent: [gap], gaps: gaps)
        try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.25])], gaps: gaps)
        let folder = ShowRecorderFolder(picked: documents, other: drive)
        #expect(folder.shows().map(\.name) == [FixtureShow.name])
        let played = try play(folder)
        #expect(played.out[0].allSatisfy { $0 == 0.25 }, "the Drive copy, from the second folder")
        #expect(played.status == "2 outputs at 48 kHz.")
    }
    @Test("Drive Gaps, with a Device copy without Gaps in the second folder: the Device copy plays",
          arguments: [false, true])
    func deviceCopyInTheSecondFolder(choosingShowsDirectly: Bool) throws {
        let (documents, shows) = try showRecorderDocuments()
        let drive = try FixtureShow.folder()
        let gap = 1_000..<2_000
        let gaps: [TakeMetadata.Gap] = [.init(copy: .drive, start: gap.lowerBound, end: gap.upperBound)]
        try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 1, levels: [0.5])], gaps: gaps)
        try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.25])], silent: [gap], gaps: gaps)
        let played = try play(ShowRecorderFolder(picked: drive, other: choosingShowsDirectly ? shows : documents))
        #expect(played.out[0].allSatisfy { $0 == 0.5 }, "the Device copy, from the second folder")
        #expect(played.status == "2 outputs at 48 kHz.")
    }
    @Test("Both copies with Gaps, one in each folder: the Gaps play as silence and the status says so")
    func gapsOnBothCopies() throws {
        let (documents, shows) = try showRecorderDocuments()
        let drive = try FixtureShow.folder()
        let rate = FixtureShow.rate
        let frames = 4 * rate
        let deviceGap = rate..<(2 * rate)
        let driveGap = (2 * rate)..<(3 * rate)
        let gaps: [TakeMetadata.Gap] = [.init(copy: .device, start: deviceGap.lowerBound, end: deviceGap.upperBound),
                                        .init(copy: .drive, start: driveGap.lowerBound, end: driveGap.upperBound)]
        try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 1, levels: [0.5])], frames: frames, silent: [deviceGap], gaps: gaps)
        try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.5])], frames: frames, silent: [driveGap], gaps: gaps)
        let played = try play(ShowRecorderFolder(picked: documents, other: drive), frames: frames)
        #expect(played.out[0][deviceGap].allSatisfy { $0 == 0 })
        #expect(played.status == "2 outputs at 48 kHz. Both copies have Gaps: 0:01–0:02 plays as silence.")
    }

    @Test("The second folder is offered for the Copy the first lacks, and never for a folder of Stems from a DAW")
    func whichCopyIsOffered() throws {
        let (documents, shows) = try showRecorderDocuments()
        try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 1, levels: [0.5])])
        let drive = try FixtureShow.folder()
        try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.5])])
        let both = try FixtureShow.folder()
        try FixtureShow.writeTake(in: both.appending(path: "Shows"), stems: [.init(usbChannel: 1, levels: [0.5])])
        try FixtureShow.writeTake(in: both, stems: [.init(usbChannel: 1, levels: [0.5])])
        let daw = try FixtureShow.folder()
        try Data().write(to: daw.appending(path: "Kick.wav"))

        #expect(ShowRecorderFolder(picked: documents).missingCopy == .drive)
        #expect(ShowRecorderFolder(picked: shows).missingCopy == .drive)
        #expect(ShowRecorderFolder(picked: drive).missingCopy == .device)
        #expect(ShowRecorderFolder(picked: both).missingCopy == nil)
        #expect(ShowRecorderFolder(picked: daw).missingCopy == nil)
    }

    @Test("With no second folder, the folder reads exactly as before")
    func noSecondFolder() throws {
        let (documents, shows) = try showRecorderDocuments()
        try FixtureShow.writeTake(in: shows, stems: [.init(usbChannel: 1, levels: [0.5])])
        let drive = try FixtureShow.folder()
        try FixtureShow.writeTake(in: drive, stems: [.init(usbChannel: 1, levels: [0.5])])
        for picked in [documents, shows, drive] {
            #expect(ShowRecorderFolder(picked: picked, other: nil) == ShowRecorderFolder(picked: picked))
        }
    }
}
#endif
