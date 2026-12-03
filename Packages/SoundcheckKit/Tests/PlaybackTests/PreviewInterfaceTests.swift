import Testing

@testable import Playback

/// The Debug preview's silent interface (#25) and its name for screenshots: the App Store frames read a real
/// interface's name, not "Preview interface (silent)" (docs/app-store/listing.md, open question 8).
@Suite("Preview interface name")
struct PreviewInterfaceTests {
    @Test func keepsTheSilentNameWhenNoneIsAsked() {
        #expect(PreviewInterface.name(asked: nil) == "Preview interface (silent)")
    }

    @Test func usesTheNameAskedFor() {
        #expect(PreviewInterface.name(asked: "X18/XR18") == "X18/XR18")
    }

    @Test func aBlankNameKeepsTheSilentOne() {
        #expect(PreviewInterface.name(asked: "  ") == "Preview interface (silent)")
    }
}
