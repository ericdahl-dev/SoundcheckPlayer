import Testing

@testable import StemFolder

@Suite("The line under Choose folder, on how to use the folder picker")
struct FolderPickerWordingTests {
    @Test("On an iPhone or iPad it says to open the folder and tap Open, not to pick the files")
    func iOSHint() {
        #expect(FolderPickerWording.hint(onMac: false) == "Open the folder, then tap Open. You don't pick the files.")
    }

    @Test("On a Mac it names no button and says tap nowhere, since the code sets no label for the panel's button")
    func macHint() {
        let hint = FolderPickerWording.hint(onMac: true)
        #expect(hint == "Select the folder itself. You don't pick the files in it.")
        #expect(!hint.lowercased().contains("tap"))
    }
}
