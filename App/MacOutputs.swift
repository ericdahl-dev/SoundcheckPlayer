#if os(macOS)
import CoreAudio
import CoreAudioIO
import Foundation
import Observation
import Playback

/// The Mac's output devices and the one to play to (#10). Which one is SoundcheckKit's OutputChoice: the operator's
/// choice, remembered by Core Audio UID, else the interface with the most outputs. Re-read when a device comes or goes.
@MainActor
@Observable
final class MacOutputs {
    private(set) var connected: [OutputChoice.Output] = []
    /// The UID the operator chose, kept while its interface is unplugged so replugging picks it again.
    private(set) var remembered: String?

    var chosen: OutputChoice.Output? { OutputChoice.pick(remembered: remembered, from: connected) }

    @ObservationIgnored private var ids: [String: AudioDeviceID] = [:]
    @ObservationIgnored private var watcher: Task<Void, Never>?
    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "outputDeviceUID"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        remembered = defaults.string(forKey: Self.key)
        reload()
        let changes = CoreAudioDevice.changes()
        watcher = Task { [weak self] in
            for await _ in changes { self?.reload() }
        }
    }

    func choose(_ output: OutputChoice.Output) {
        remembered = output.uid
        defaults.set(output.uid, forKey: Self.key)
    }

    /// The chosen device's Core Audio ID, or nil for the Mac's default output.
    var chosenDeviceID: AudioDeviceID? { chosen.flatMap { ids[$0.uid] } }

    func reload() {
        var found: [OutputChoice.Output] = []
        var ids: [String: AudioDeviceID] = [:]
        for id in Self.deviceIDs() {
            let outputs = Self.outputChannels(of: id)
            guard outputs > 0, let uid = Self.string(kAudioDevicePropertyDeviceUID, of: id) else { continue }
            found.append(.init(uid: uid, name: Self.string(kAudioObjectPropertyName, of: id) ?? uid, outputs: outputs))
            ids[uid] = id
        }
        self.ids = ids
        connected = found
    }

    // MARK: - Core Audio

    private static func deviceIDs() -> [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices,
                                                 mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    private static func outputChannels(of id: AudioDeviceID) -> Int {
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreamConfiguration,
                                                 mScope: kAudioObjectPropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, raw) == noErr else { return 0 }
        let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return list.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    private static func string(_ selector: AudioObjectPropertySelector, of id: AudioDeviceID) -> String? {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr, let value else { return nil }
        return value.takeRetainedValue() as String
    }
}
#endif
