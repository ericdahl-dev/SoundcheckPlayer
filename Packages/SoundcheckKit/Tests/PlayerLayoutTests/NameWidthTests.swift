#if canImport(AppKit)
import AppKit
import Testing

@testable import PlayerLayout

/// The rule's width estimate against the system font itself (SF, as on the iPhone), so a name judged to fit does (#53).
@Suite("Stem name widths (#53)")
struct NameWidthTests {
    @Test("The estimate is never narrower than SF semibold, for #52's names and all-capital ones",
          arguments: ["Kick", "Snare", "Overheads", "Bass", "Gtr", "Keys", "Lead Vox", "BGV", "Sax", "Ambience", "Playback", "OH WIDE"])
    func estimateCoversSF(name: String) {
        for size in [LaneNames.minimumReadableSize, LaneNames.fullSize] {
            let font = NSFont.systemFont(ofSize: size, weight: .semibold)
            let measured = (name as NSString).size(withAttributes: [.font: font]).width
            #expect(LaneNames.width(of: name, pointSize: size) >= measured, "\(name) at \(size) pt is \(measured) pt wide")
        }
    }
}
#endif
