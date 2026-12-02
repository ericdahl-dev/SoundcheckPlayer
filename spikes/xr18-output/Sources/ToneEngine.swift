import AVFoundation
import Observation

/// Plays a test pattern on every output of the USB audio interface: output n repeats n short beeps, then a pause,
/// so each USB return is easy to tell apart on the desk's meters. One output can be played alone.
@MainActor @Observable
final class ToneEngine {
    private(set) var report = "Not started"
    private(set) var outputChannels = 0
    private(set) var sampleRate = 0.0
    private(set) var isPlaying = false
    /// Output to play alone (from 1), or nil for all of them.
    var solo: Int? { didSet { state.solo = solo ?? 0 } }
    /// How the app's channels are handed to the interface. Outputs 1-2 were silent with Discrete (2026-12-01): the
    /// interface may label them Left/Right, and a format whose channels are all "discrete" can lose them.
    enum Layout: String, CaseIterable, Identifiable {
        case device = "Device layout", discrete = "Discrete", channelMap = "Discrete + map"
        var id: String { rawValue }
    }
    var layout: Layout = .device

    private let engine = AVAudioEngine()
    private let state = RenderState()
    private var source: AVAudioSourceNode?

    func prepare() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let most = session.maximumOutputNumberOfChannels
            try? session.setPreferredOutputNumberOfChannels(most)
            outputChannels = session.outputNumberOfChannels
            sampleRate = session.sampleRate
            let ports = session.currentRoute.outputs
                .map { "\($0.portName) (\($0.portType.rawValue), \($0.channels?.count ?? 0) ch)" }
                .joined(separator: ", ")
            let labels = (session.currentRoute.outputs.first?.channels ?? [])
                .map { "\($0.channelNumber):\($0.channelLabel)" }.joined(separator: " ")
            report = "Route: \(ports.isEmpty ? "none" : ports)\nMaximum outputs: \(most), using: \(outputChannels)\n"
                + "Sample rate: \(Int(sampleRate)) Hz\nIO buffer: \(Int(session.ioBufferDuration * 1000)) ms\n"
                + "Channel labels: \(labels.isEmpty ? "none" : labels)"
        } catch {
            report = "Audio session failed: \(error.localizedDescription)"
        }
    }

    func play() {
        guard !isPlaying else { return }
        prepare()
        let channels = AVAudioChannelCount(max(outputChannels, 1))
        let hardware = engine.outputNode.outputFormat(forBus: 0)
        let hardwareTag = hardware.channelLayout.map { String(format: "0x%08X", $0.layoutTag) } ?? "none"
        report += "\nHardware layout: \(hardwareTag), \(hardware.channelCount) ch"
        let chosen: AVAudioChannelLayout?
        if layout == .device, let device = hardware.channelLayout, hardware.channelCount == channels {
            chosen = device
        } else {
            chosen = AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | channels)
        }
        guard let chosen else { report += "\nNo channel layout for \(channels) outputs"; return }
        let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, interleaved: false,
                                   channelLayout: chosen)
        if layout == .channelMap {
            engine.outputNode.auAudioUnit.channelMap = (0..<Int(channels)).map { NSNumber(value: $0) }
        } else {
            engine.outputNode.auAudioUnit.channelMap = nil
        }
        report += "\nPlaying with: \(layout.rawValue)"
        state.sampleRate = sampleRate
        state.frame = 0
        let node = Self.makeSource(format: format, state: state)
        engine.attach(node)
        engine.connect(node, to: engine.outputNode, format: format)
        source = node
        do {
            try engine.start()
            isPlaying = true
            report += "\nEngine output format: \(engine.outputNode.outputFormat(forBus: 0).channelCount) ch"
        } catch {
            report += "\nEngine failed: \(error.localizedDescription)"
            stop()
        }
    }

    /// Built outside the main actor: a closure made inside a @MainActor method is main-actor isolated, and Swift 6
    /// traps (dispatch_assert_queue) when the audio thread calls it.
    nonisolated private static func makeSource(format: AVAudioFormat, state: RenderState) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            state.render(frameCount: Int(frameCount), into: UnsafeMutableAudioBufferListPointer(audioBufferList))
            return noErr
        }
    }

    func stop() {
        engine.stop()
        if let source { engine.detach(source) }
        source = nil
        isPlaying = false
    }
}

/// What the audio thread reads. Plain stored values only: nothing here allocates or locks while rendering.
final class RenderState: @unchecked Sendable {
    var sampleRate = 48_000.0
    var frame = 0
    var solo = 0

    func render(frameCount: Int, into buffers: UnsafeMutableAudioBufferListPointer) {
        let beep = 0.07, gap = 0.05, rest = 0.35
        for (index, buffer) in buffers.enumerated() {
            guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
            let channel = index + 1
            let beeps = Double(channel)
            let cycle = beeps * (beep + gap) + rest
            for i in 0..<frameCount {
                let t = Double(frame + i) / sampleRate
                let inCycle = t.truncatingRemainder(dividingBy: cycle)
                let slot = inCycle.truncatingRemainder(dividingBy: beep + gap)
                let on = inCycle < beeps * (beep + gap) && slot < beep && (solo == 0 || solo == channel)
                data[i] = on ? Float(0.25 * sin(2 * Double.pi * 1_000 * t)) : 0
            }
        }
        frame += frameCount
    }
}
