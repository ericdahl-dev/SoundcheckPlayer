/// The status line under what's playing: the output, any conversion, and channels that won't be heard. Plain words for
/// a gig (Eric, 2026-12-02: on the iPhone's speaker, "No output for USB 3, 4, 5, …" was noise).
public enum PlaybackStatus {
    /// - Parameters:
    ///   - outputs: the interface's output count.
    ///   - outputRate: its sample rate.
    ///   - sourceRates: the rates of the files playing.
    ///   - usedChannels: the channels that have a Stem.
    ///   - unplayableChannels: those past the interface's outputs.
    ///   - unassignedFiles: files of a folder of Stems with no channel.
    ///   - previewMix: every Stem is mixed to the outputs for prep (#39).
    public static func text(outputs: Int, outputRate: Double, sourceRates: [Double], usedChannels: [Int],
                            unplayableChannels: [Int], unassignedFiles: Int = 0, previewMix: Bool = false) -> String {
        var parts = ["\(outputs) output\(outputs == 1 ? "" : "s") at \(rate(outputRate))."]
        let others = Set(sourceRates.filter { $0 != outputRate }).sorted()
        if !others.isEmpty {
            parts.append("Converting from \(list(others.map(number))) kHz.")
        }
        if previewMix {
            // A prep preview on a phone or headphones, never the per-channel soundcheck (#39).
            parts.append("Preview: every Stem mixed to \(outputs == 1 ? "mono" : "stereo"), for prep only.")
            parts.append("Connect the mixer to soundcheck.")
        } else if !unplayableChannels.isEmpty {
            if outputs <= 2 {
                // A phone or iPad's own speaker or headphones: say what is heard and how to hear the rest.
                let here = outputs == 1 ? "channel 1" : "channels 1–2"
                let heard = usedChannels.contains { $0 <= outputs }
                parts.append(heard ? "Only \(here) \(outputs == 1 ? "plays" : "play") here." : "Nothing on \(here) to play here.")
                parts.append("Connect the mixer to hear all \(Set(usedChannels).count).")
            } else {
                let missing = Set(unplayableChannels)
                parts.append("No output for channel\(missing.count == 1 ? "" : "s") \(ranges(Array(missing))).")
            }
        }
        if unassignedFiles > 0 {
            parts.append(unassignedFiles == 1 ? "1 file has no channel and won't play."
                                              : "\(unassignedFiles) files have no channel and won't play.")
        }
        return parts.joined(separator: " ")
    }

    /// 44100 as "44.1 kHz", 48000 as "48 kHz".
    public static func rate(_ hz: Double) -> String { "\(number(hz)) kHz" }

    /// Channel numbers as ranges: [3, 4, 5, 7, 12, 13] as "3–5, 7 and 12–13".
    public static func ranges(_ channels: [Int]) -> String {
        var runs: [ClosedRange<Int>] = []
        for channel in Set(channels).sorted() {
            if let last = runs.last, last.upperBound + 1 == channel {
                runs[runs.count - 1] = last.lowerBound...channel
            } else {
                runs.append(channel...channel)
            }
        }
        return list(runs.map { $0.count == 1 ? "\($0.lowerBound)" : "\($0.lowerBound)–\($0.upperBound)" })
    }

    /// A rate in kHz without the unit: 44.1, 48.
    private static func number(_ hz: Double) -> String {
        let tenths = Int((hz / 100).rounded())
        return tenths % 10 == 0 ? "\(tenths / 10)" : "\(tenths / 10).\(tenths % 10)"
    }

    /// "a", "a and b", "a, b and c".
    private static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
}
