/// Reads one Stem's audio for playback, on the feeder thread (never the audio thread).
public protocol StemReading: AnyObject {
    /// 1 for a mono Stem, 2 for a stereo pair.
    var channelCount: Int { get }
    /// Reads up to `frames` frames into `channels` (one buffer per channel, each at least `frames` long, planar) and
    /// returns how many it read: fewer near the end, 0 at the end.
    func read(into channels: [UnsafeMutablePointer<Float>], frames: Int) throws -> Int
}

/// One Stem to play: the USB Channels it was recorded from (from 1; two for a stereo pair, left then right) and its
/// reader. Each goes back to the output, the USB return, of the same number.
public struct PlaybackStem {
    public let usbChannels: [Int]
    public let reader: any StemReading

    public init(usbChannels: [Int], reader: any StemReading) {
        self.usbChannels = usbChannels
        self.reader = reader
    }
}
