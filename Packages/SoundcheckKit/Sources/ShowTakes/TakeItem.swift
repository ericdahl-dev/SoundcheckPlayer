import Foundation
import Playback
import Shows

extension PlaybackItem {
    /// A ShowRecorder Take (#5): each Stem on the USB returns of the channels it was recorded from (both of a stereo
    /// pair's), returns with no Stem silent, as long as its longest Stem, with the operator's Markers, and a word about
    /// any Gaps that play as silence.
    /// - Parameter open: opens a Stem file at the interface's rate.
    public init(take showTake: ShowTake, open: @escaping @Sendable (_ file: URL, _ outputSampleRate: Double) throws -> any StemReading) {
        let take = showTake.contents
        self.init(
            stems: take.stems.map { stem in
                let file = stem.file
                return .init(name: stem.name, usbChannels: stem.usbChannels) { rate in try open(file, rate) }
            },
            sampleRate: Double(take.sampleRate), lengthFrames: TakeTransport.open(take).lengthFrames,
            markers: take.markers.map(\.position), sourceRates: [Double(take.sampleRate)], note: showTake.gapNote)
    }

    #if canImport(AVFAudio)
    /// A ShowRecorder Take, its Stems read from their files and converted to the interface's rate.
    public init(take: ShowTake) {
        self.init(take: take) { file, rate in try AudioFileStemReader(url: file, outputSampleRate: rate) }
    }
    #endif
}
