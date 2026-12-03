#if canImport(SwiftUI)
import Meters
import Testing

@testable import PlayerLayout

/// The widths the player screen gives its meters (#53), from App/PlayerScreen.swift.
private enum Screen {
    /// iPhone portrait: the screen less the meters' 12 pt sides.
    static let portrait = 393.0 - 24
    /// iPhone landscape: 852 pt less the 59 pt safe area on each side, the 260 pt transport column with its 8 pt
    /// trailing gap, and the meters' 12 pt sides.
    static let landscape = 852.0 - 59 * 2 - 268 - 24
    /// iPad Air 11-inch portrait, less the meters' sides.
    static let iPad = 820.0 - 24
    static let portraitMeterHeight = 480.0
    static let landscapeMeterHeight = 220.0
}

/// #52's fixture Take: 18 lanes with long names, two stereo pairs and empty channels.
private let take: [String?] = [
    "Kick", "Snare", "Overheads", "Overheads", "Bass", nil, "Gtr", "Keys", "Lead Vox", "BGV", nil, nil, "Sax", nil,
    "Ambience", "Ambience", "Playback", "Playback",
]

private func style(_ lanes: Int, width: Double, height: Double, compact: Bool, names: [String?] = take) -> LaneNameStyle {
    LaneNames.style(layout: MeterLaneLayout(channelCount: lanes, availableWidth: width), meterHeight: height,
                    names: Array(names.prefix(lanes)), compact: compact)
}

@Suite("Stem names on the player screen's meters (#53)")
struct LaneNamesTests {
    @Test("iPhone portrait, 8, 16 and 18 lanes of long names: written along the lanes, never cut short", arguments: [8, 16, 18])
    func portraitLongNames(lanes: Int) {
        let chosen = style(lanes, width: Screen.portrait, height: Screen.portraitMeterHeight, compact: false)
        guard case .alongLanes(let size) = chosen else {
            Issue.record("\(lanes) lanes: \(chosen), expected names along the lanes")
            return
        }
        #expect(size >= LaneNames.minimumReadableSize && size <= LaneNames.fullSize)
        // The longest name's chip, padding and all, fits the length it's given at that size.
        #expect(LaneNames.chipLength(of: "Overheads", pointSize: size) <= Screen.portraitMeterHeight * LaneNames.lengthShare)
    }

    @Test("iPhone landscape, 16 and 18 lanes: names along the lanes, not bare color bars", arguments: [16, 18])
    func landscapeLongNames(lanes: Int) {
        let chosen = style(lanes, width: Screen.landscape, height: Screen.landscapeMeterHeight, compact: true)
        guard case .alongLanes(let size) = chosen else {
            Issue.record("\(lanes) lanes: \(chosen), expected names along the lanes")
            return
        }
        #expect(size >= LaneNames.minimumReadableSize)
    }

    @Test("iPhone landscape, 8 lanes of long names: along the lanes too, as a chip would cut \"Overheads\"")
    func landscapeEightLong() {
        #expect(style(8, width: Screen.landscape, height: Screen.landscapeMeterHeight, compact: true).isAlongLanes)
    }

    @Test("Short names that fit a lane at a readable size keep ShowKit's chips under the meters", arguments: [false, true])
    func shortNamesKeepChips(compact: Bool) {
        let short = ["Kick", "Snare", "Bass", "Gtr", "Keys", "Sax", "Vox", "Pads"]
        let width = compact ? Screen.landscape : Screen.portrait
        #expect(style(8, width: width, height: 300, compact: compact, names: short) == .underLanes)
    }

    @Test("A wide lane keeps ShowKit's chips, using SourceNameLines' two lines (\"Lead / Vox\")")
    func wideLanesKeepChips() {
        #expect(style(4, width: Screen.iPad, height: 900, compact: false, names: ["Kick", "Lead Vox", "Overheads", "Ambience"]) == .underLanes)
    }

    @Test("Compact screens: ShowKit shows chips for 8 lanes or fewer, so 9 short names go along the lanes")
    func compactNineLanes() {
        let short = ["K", "S", "B", "G", "Ke", "Sa", "V", "P", "T"]
        #expect(style(9, width: 2_000, height: 300, compact: true, names: short).isAlongLanes)
    }

    @Test("iPad, 18 lanes of #52's names: along the lanes, as \"Overheads\" didn't fit a chip there either")
    func iPad() {
        #expect(style(18, width: Screen.iPad, height: 1_200, compact: false).isAlongLanes)
    }

    @Test("A short Mac window (meters 200 pt tall): the chip shrinks until \"Overheads\" fits, padding and all")
    func shortMeters() {
        let chosen = style(18, width: 1_800 / 2 - 24, height: 200, compact: false)
        guard case .alongLanes(let size) = chosen else {
            Issue.record("\(chosen), expected names along the lanes")
            return
        }
        #expect(LaneNames.chipLength(of: "Overheads", pointSize: size) <= 200 * LaneNames.lengthShare)
    }

    @Test("One size for the whole row: the largest at which the longest name fits, never under the floor")
    func oneSize() {
        let shortRow = style(18, width: Screen.portrait, height: Screen.portraitMeterHeight, compact: false,
                             names: Array(repeating: "Kick", count: 18))
        #expect(shortRow == .alongLanes(pointSize: LaneNames.fullSize))
        let longRow = style(18, width: Screen.portrait, height: 120, compact: false, names: ["Lead Vocal Left Side"] + Array(repeating: nil, count: 17))
        #expect(longRow == .alongLanes(pointSize: LaneNames.minimumReadableSize))
    }

    @Test("Lanes too narrow for a readable line (32 on an iPhone): the touched lane's name")
    func tooNarrow() {
        let names = (1...32).map { "Ch \($0)" }
        #expect(style(32, width: Screen.portrait, height: Screen.portraitMeterHeight, compact: false, names: names) == .onTouch)
    }

    @Test("No names, nothing to place: ShowKit's own labels")
    func noNames() {
        #expect(style(18, width: Screen.portrait, height: Screen.portraitMeterHeight, compact: false, names: Array(repeating: nil, count: 18)) == .underLanes)
    }

    @Test("The lane under a touch, in the row as MeterGrid centers it; none in a gap or past the ends")
    func laneAtX() {
        // Two 64 pt lanes, 4 pt apart, centered in 300 pt: they start at 84.
        let layout = MeterLaneLayout(channelCount: 2, availableWidth: 300)
        #expect(LaneNames.lane(atX: 90, layout: layout, width: 300) == 0)
        #expect(LaneNames.lane(atX: 150, layout: layout, width: 300) == nil, "the gap between the lanes")
        #expect(LaneNames.lane(atX: 160, layout: layout, width: 300) == 1)
        #expect(LaneNames.lane(atX: 10, layout: layout, width: 300) == nil)
        #expect(LaneNames.laneStart(0, layout: layout, width: 300) == 84)
    }
}

private extension LaneNameStyle {
    var isAlongLanes: Bool { if case .alongLanes = self { true } else { false } }
}
#endif
