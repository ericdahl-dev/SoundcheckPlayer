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
}
#endif
