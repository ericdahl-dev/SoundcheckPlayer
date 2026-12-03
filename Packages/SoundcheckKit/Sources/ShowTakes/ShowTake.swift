import Destinations
import Foundation
import Shows
import TakeFile

/// A ShowRecorder Take ready to play (#5): the Copy ShowKit chose and what to say about its Gaps.
public struct ShowTake: Equatable, Sendable {
    public var contents: TakeContents
    /// Whether the folder also holds the Take's other Copy. ShowKit plays one without Gaps when there is one, so a
    /// chosen Copy with Gaps means the other has Gaps too, or isn't here.
    public var otherCopyHere: Bool

    public init(contents: TakeContents, otherCopyHere: Bool) {
        self.contents = contents
        self.otherCopyHere = otherCopyHere
    }

    /// The stretches of the chosen Copy that play as silence, in Take frames: its Gaps that weren't Repaired.
    public var silentSpans: [Range<Int>] {
        let copy = contents.copy
        let metadata = contents.metadata
        return metadata.gaps.filter { $0.copy == copy }
            .filter { gap in
                !metadata.repairs.contains {
                    $0.copy == copy && $0.start == gap.start && $0.end == gap.end && $0.outcome == .repaired
                }
            }
            .map { $0.start..<max($0.end, $0.start) }
    }

    /// What the operator hears about the Gaps, in plain words, or nil when nothing plays as silence.
    public var gapNote: String? {
        let spans = silentSpans
        guard !spans.isEmpty else { return nil }
        let rate = max(contents.sampleRate, 1)
        let times = spans.map { "\(Self.clock($0.lowerBound / rate))–\(Self.clock(($0.upperBound + rate - 1) / rate))" }
        let silence = "\(Self.list(times)) \(spans.count == 1 ? "plays" : "play") as silence."
        guard !otherCopyHere else { return "Both copies have Gaps: " + silence }
        let other: DestinationKind = contents.copy == .device ? .drive : .device
        return "The \(contents.copy.name) copy has Gaps and its \(other.name) copy isn't here: " + silence
    }

    /// Whole seconds as "1:02".
    private static func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }

    /// "a", "a and b", "a, b and c".
    private static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
}
