#if canImport(SwiftUI)
import Meters

/// Where the player screen writes each Stem's name on its meters (#53). One choice for the whole row, as ShowKit picks
/// one number size for the row.
public enum LaneNameStyle: Equatable, Sendable {
    /// ShowKit's own name chips under the meters (`MeterGrid`): every name fits its lane at a readable size, on one
    /// line or on `SourceNameLines`' two.
    case underLanes
    /// Up each lane, from its foot, at this size: a chip would cut names short ("Ki…") or turn into a bare color bar.
    case alongLanes(pointSize: Double)
    /// Lanes too narrow for even a line of text (32 on an iPhone): the name of the lane being touched.
    case onTouch
}

/// The rule behind `LaneNameStyle`, on top of ShowKit's `MeterLaneLayout` (each lane's width) and `SourceNameLines`
/// (where a chip breaks a name). Pure, so it's tested without a screen.
public enum LaneNames {
    /// caption2 at the default text size, the size ShowKit's chips start from.
    public static let fullSize = 11.0
    /// The smallest a name gets, so it can still be read in a dark room. ShowKit's chips go down to 0.6 of caption2
    /// (6.6 pt), where #52's screenshots showed "Ki…" and "Overhea…".
    public static let minimumReadableSize = 9.0
    /// How wide one character of a semibold name is, per point of font size: a capital, and anything else. A little
    /// over SF's widest at 9 and 11 pt (checked against the font in the tests), so a name judged to fit does.
    public static let capitalWidthPerPoint = 0.76
    public static let widthPerPoint = 0.63
    /// A line's height per point of font size, for a name written up a lane.
    public static let lineHeightPerPoint = 1.25
    /// A chip's padding along its length, 4 pt at each end with the stroke.
    public static let chipPadding = 10.0
    /// What a chip's text loses to its padding and border (2 pt a side, and the stroke).
    public static let chipInset = 6.0
    /// The share of a meter's height a name written up it may cover: its foot, the quiet end (below -36 dBFS), so the
    /// target band and the hot zone stay clear.
    public static let lengthShare = 0.4
    /// ShowKit's `MeterGrid` shows names on a compact (landscape iPhone) screen only up to this many lanes.
    public static let compactNamedLanes = 8

    public static func style(layout: MeterLaneLayout, meterHeight: Double, names: [String?], compact: Bool) -> LaneNameStyle {
        let named = names.compactMap { $0 }.filter { !$0.isEmpty }
        guard !named.isEmpty else { return .underLanes }
        let room = layout.laneWidth - chipInset
        // A compact chip is one line; a full one breaks between words (SourceNameLines).
        let chipLines = named.flatMap { compact ? [$0] : SourceNameLines.split($0) }
        let chipsFit = (!compact || layout.channelCount <= compactNamedLanes)
            && chipLines.allSatisfy { width(of: $0, pointSize: minimumReadableSize) <= room }
        if chipsFit { return .underLanes }
        // Written up the lane: the lane's width is the line's height, the meter's foot is its length.
        let thickest = (layout.laneWidth - 2) / lineHeightPerPoint
        guard thickest >= minimumReadableSize else { return .onTouch }
        // The size at which the longest name's chip, padding and all, takes the meter's foot.
        let longest = named.map { width(of: $0, pointSize: 1) }.max() ?? 1
        let fitsLength = (meterHeight * lengthShare - chipPadding) / longest
        let size = min(fullSize, thickest, fitsLength)
        // Rounded down to a hundredth of a point, as ShowKit rounds its numbers; never under the floor, where a longer
        // name takes more than the meter's foot.
        return .alongLanes(pointSize: max((size * 100).rounded(.down) / 100, minimumReadableSize))
    }

    /// About how wide `text` is at `pointSize`.
    public static func width(of text: String, pointSize: Double) -> Double {
        text.reduce(0) { $0 + ($1.isUppercase ? capitalWidthPerPoint : widthPerPoint) } * pointSize
    }

    /// Where lane `index` (from 0) starts, in a row `width` wide, centered as `MeterGrid` centers it.
    public static func laneStart(_ index: Int, layout: MeterLaneLayout, width: Double) -> Double {
        let count = Double(layout.channelCount)
        let total = count * layout.laneWidth + max(count - 1, 0) * layout.spacing
        return (width - total) / 2 + Double(index) * (layout.laneWidth + layout.spacing)
    }

    /// How long a name's chip is, written up a lane: the name and its padding.
    public static func chipLength(of name: String, pointSize: Double) -> Double {
        width(of: name, pointSize: pointSize) + chipPadding
    }

    /// The lane (from 0) under `x`; nil in a gap between lanes or past either end.
    public static func lane(atX x: Double, layout: MeterLaneLayout, width: Double) -> Int? {
        let offset = x - laneStart(0, layout: layout, width: width)
        let step = layout.laneWidth + layout.spacing
        guard offset >= 0, step > 0 else { return nil }
        let index = Int(offset / step)
        guard index < layout.channelCount, offset - Double(index) * step <= layout.laneWidth else { return nil }
        return index
    }
}
#endif
