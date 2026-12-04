import Testing

@testable import StemFolder

@Suite("The line under Choose folder, on how to use the folder picker")
struct FolderPickerWordingTests {
    static let iOS = FolderPickerWording.hint(onMac: false)
    static let mac = FolderPickerWording.hint(onMac: true)

    @Test("On an iPhone or iPad it says to go to the folder and tap Open, and that the gray files aren't picked")
    func iOSHint() {
        #expect(Self.iOS == "Go to the folder, then tap Open. The files look gray; you don't pick them.")
    }

    // Apple's docs don't say whether a folder-only Open panel draws files gray, so the Mac line doesn't claim it.
    @Test("On a Mac it names no button and says neither tap nor click, since the code sets no label for the button")
    func macHint() {
        #expect(Self.mac == "Select the folder. You don't pick the files in it.")
        #expect(!Self.mac.lowercased().contains("tap"))
        #expect(!Self.mac.lowercased().contains("click"))
        #expect(!Self.mac.contains("Open"))
        #expect(!Self.mac.lowercased().contains("gray"))
    }

    // Any level opens now (#143): ShowRecorder's folder, one Show, one Take, or a folder of Stems.
    @Test("Neither steers away from a Show or a Take", arguments: [iOS, mac])
    func anyLevel(hint: String) {
        #expect(!hint.contains("Show"))
        #expect(!hint.contains("Take"))
    }
}
