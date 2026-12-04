import Destinations
import Testing

@testable import ShowTakes

@Suite("The second folder's footer (#46, #143)")
struct OtherCopyFolderWordingTests {
    @Test("On an iPhone or iPad the Device copy's line says any level works: ShowRecorder's folder, one Show or one Take",
          arguments: [(false, "On My iPhone"), (true, "On My iPad")])
    func deviceCopyOnIOS(onPad: Bool, place: String) {
        #expect(OtherCopyFolderWording.footer(missing: .device, onMac: false, onPad: onPad)
            == "Choose \(place) › ShowRecorder, or one Show or one Take in it. "
            + "A Take whose Drive copy has Gaps then plays from the Device copy.")
    }

    @Test("On a Mac the Device copy's line names no place")
    func deviceCopyOnMac() {
        #expect(OtherCopyFolderWording.footer(missing: .device, onMac: true, onPad: false)
            == "A Take whose Drive copy has Gaps then plays from the Device copy.")
    }

    @Test("The Drive copy's line is the same everywhere", arguments: [(false, false), (false, true), (true, false)])
    func driveCopy(onMac: Bool, onPad: Bool) {
        #expect(OtherCopyFolderWording.footer(missing: .drive, onMac: onMac, onPad: onPad)
            == "A Take whose Device copy has Gaps then plays from the Drive copy.")
    }
}
