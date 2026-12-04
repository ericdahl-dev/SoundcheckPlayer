import Foundation
import Testing

@testable import StemFolder

@Suite("Where the folder picker starts, once a folder is remembered (#143)")
struct FolderPickerStartTests {
    static let shows = URL(fileURLWithPath: "/Volumes/T7 Shield/ShowRecorder/Shows", isDirectory: true)
    static let device = URL(fileURLWithPath: "/private/var/mobile/Containers/Data/Application/ShowRecorder", isDirectory: true)

    // An iPhone's picker is handed only a folder the app was given: the forums report it ignores any other.
    @Test("On an iPhone or iPad the first picker starts in the remembered folder itself")
    func iOSStartsInTheFolder() {
        #expect(FolderPickerStart.url(for: .folder, folder: Self.shows, otherCopy: nil, onMac: false) == Self.shows)
    }

    // On a Mac a folder is chosen by selecting it in the folder above, where its siblings are too.
    @Test("On a Mac the first picker starts in the folder above, where the remembered folder and its siblings are listed")
    func macStartsInTheFolderAbove() {
        let start = FolderPickerStart.url(for: .folder, folder: Self.shows, otherCopy: nil, onMac: true)

        #expect(start?.path == "/Volumes/T7 Shield/ShowRecorder")
    }

    @Test("A deep pick, one Take's folder, starts the same way: in it on an iPhone, in its Show's folder on a Mac")
    func deepPick() {
        let take = Self.shows.appending(path: "Friday Gig/Take 2", directoryHint: .isDirectory)

        #expect(FolderPickerStart.url(for: .folder, folder: take, otherCopy: nil, onMac: false) == take)
        #expect(FolderPickerStart.url(for: .folder, folder: take, otherCopy: nil, onMac: true)?.path
            == "/Volumes/T7 Shield/ShowRecorder/Shows/Friday Gig")
    }

    @Test("With no remembered folder nothing is passed, so the picker starts where the system chooses, as before",
          arguments: [FolderPickerStart.Picker.folder, .otherCopy], [true, false])
    func nothingRemembered(picker: FolderPickerStart.Picker, onMac: Bool) {
        #expect(FolderPickerStart.url(for: picker, folder: nil, otherCopy: nil, onMac: onMac) == nil)
    }

    @Test("The first picker never starts from the second folder")
    func firstPickerIgnoresTheSecondFolder() {
        #expect(FolderPickerStart.url(for: .folder, folder: nil, otherCopy: Self.device, onMac: false) == nil)
        #expect(FolderPickerStart.url(for: .folder, folder: Self.shows, otherCopy: Self.device, onMac: false) == Self.shows)
    }

    @Test("The second folder's picker starts from its own remembered folder")
    func secondPickerStartsFromItsOwn() {
        #expect(FolderPickerStart.url(for: .otherCopy, folder: Self.shows, otherCopy: Self.device, onMac: false) == Self.device)
        #expect(FolderPickerStart.url(for: .otherCopy, folder: Self.shows, otherCopy: Self.device, onMac: true)?.path
            == "/private/var/mobile/Containers/Data/Application")
    }

    @Test("With no second folder yet, its picker starts from the first folder")
    func secondPickerFallsBackToTheFirst() {
        #expect(FolderPickerStart.url(for: .otherCopy, folder: Self.shows, otherCopy: nil, onMac: false) == Self.shows)
        #expect(FolderPickerStart.url(for: .otherCopy, folder: Self.shows, otherCopy: nil, onMac: true)?.path
            == "/Volumes/T7 Shield/ShowRecorder")
    }

    @Test("A Mac volume's top folder has nothing above it to start in, so the picker starts in it")
    func macRootStaysPut() {
        let root = URL(fileURLWithPath: "/", isDirectory: true)

        #expect(FolderPickerStart.url(for: .folder, folder: root, otherCopy: nil, onMac: true)?.path == "/")
    }

    @Test("Only a folder on disk is passed on")
    func notAFileURL() throws {
        let web = try #require(URL(string: "https://example.com/Shows"))

        #expect(FolderPickerStart.url(for: .folder, folder: web, otherCopy: nil, onMac: false) == nil)
    }
}
