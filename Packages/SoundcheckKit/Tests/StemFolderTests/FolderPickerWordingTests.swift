import Testing

@testable import StemFolder

@Suite("The line under Choose folder, on how to use the folder picker")
struct FolderPickerWordingTests {
    static let iOS = FolderPickerWording.hint(onMac: false)
    static let mac = FolderPickerWording.hint(onMac: true)

    @Test("On an iPhone or iPad it names the folder to stop at, then says to tap Open, not to pick the files")
    func iOSHint() {
        #expect(Self.iOS == "Go to the folder that holds your Shows, not into one Show or Take, or to your folder of Stems. "
            + "Then tap Open. You don't pick the files.")
    }

    @Test("On a Mac it names no button and says tap nowhere, since the code sets no label for the panel's button")
    func macHint() {
        #expect(Self.mac == "Select the folder that holds your Shows, not one Show or Take, or your folder of Stems. "
            + "You don't pick the files in it.")
        #expect(!Self.mac.lowercased().contains("tap"))
    }

    // One Show's folder or one Take's folder loads nothing (#143), so the line must not send people into one.
    @Test("Both name the level that loads: the folder holding the Shows, or a folder of Stems", arguments: [iOS, mac])
    func namesTheLevel(hint: String) {
        #expect(hint.contains("the folder that holds your Shows"))
        #expect(hint.contains("one Show or Take"))
        #expect(hint.contains("your folder of Stems"))
    }
}
