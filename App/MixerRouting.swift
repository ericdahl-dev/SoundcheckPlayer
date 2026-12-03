import Foundation
import MixerLink
import MixerSwitch
import Observation
import StemFolder

/// Switching the Mixer's inputs to USB for playback, and putting them back (#8). X-Air mixers (XR18, MR18), and,
/// only where `X32SwitchAvailability` offers it, an X32 or M32 by blocks of 8 (#104): not yet confirmed on a real X32
/// or M32, checked against fakes and the simulator scene only.
///
/// Nothing is sent before the operator agrees. The switch itself, saved and confirmed, is MixerSwitch's SwitchSession
/// (#34); this keeps the address, Find Mixers and the wording.
@MainActor
@Observable
final class MixerRouting {
    /// What a switch changed, kept until it's restored. Same stored form as before MixerSwitch.
    typealias Pending = PendingSwitch

    var address: String {
        didSet {
            UserDefaults.standard.set(address, forKey: Self.addressKey)
            session.host = address.isEmpty ? nil : address
        }
    }
    var pending: Pending? { session.pending }
    private let session: SwitchSession
    /// Play on a Take or a folder of Stems, through this session's Mixer (#32).
    let flow: StartFlow
    private(set) var found: [FoundMixer] = []
    private(set) var isSearching = false
    /// How the last switch or restore went.
    private(set) var message: String?
    /// How the last Find mixers went, kept apart from switch results.
    private(set) var searchMessage: String?
    /// Why the last restore didn't go through, shown on the restore banner until it does. From the session, which
    /// clears it on a new switch (#36).
    var restoreProblem: String? {
        guard let pending else { return nil }
        switch session.restoreProblem {
        case .notConfirmed(let off): return "\(off.summary) didn't go back. Check the mixer, then press Restore again."
        case .unreachable: return "Couldn't reach the mixer at \(pending.host). Join its network, then press Restore again."
        case .trimsNotConfirmed(let off):
            return "\(Self.trimSummary(off)) didn't go back. Check the mixer, then press Restore again."
        case .confirmed, .otherMixerPending, .restoreFirst, .blocksOnly, nil: return nil  // a restore is never refused (#64)
        }
    }
    private(set) var isRestoring = false

    /// The restore banner's line: what's still on USB, or, after only Mixer sheet changes to AD or the trims (#76),
    /// that they were changed.
    static func pendingLine(_ pending: PendingSwitch) -> String {
        let summary = pending.change.summary
        guard summary != "Nothing" else { return "Inputs or USB trims were changed on the mixer." }
        return "\(summary) \(ChannelWording.isPlural(summary) ? "are" : "is") still playing from USB."
    }

    /// "The USB trims on channels 1, 7 and the aux return", for a trim write the Mixer didn't confirm (#76).
    static func trimSummary(_ trims: USBReturnTrims) -> String {
        let on = USBReturnRouting(channels: trims.channels.mapValues { _ in true }, auxReturn: trims.auxReturn.map { _ in true })
        return "The USB trims on \(on.summary.prefix(1).lowercased() + on.summary.dropFirst())"
    }

    private static let addressKey = "mixerAddress"
    /// The XR18's own Wi-Fi access point.
    static let xr18WiFi = "192.168.1.1"
    /// X-Air mixers listen for OSC on UDP 10024.
    static let xAirPort: UInt16 = 10024
    /// The X32 and M32 listen on UDP 10023 (#104).
    static let x32Port: UInt16 = 10023

    /// Whether this build switches an X32 or M32 (#104): Debug and TestFlight builds, not the App Store build.
    static let switchesX32 = X32SwitchAvailability.isAvailableInThisBuild

    /// The heading over the Mixer's address. It names the X32 and M32 only where their switch is offered.
    static let addressHeading = switchesX32 ? "Mixer (X-Air; X32 and M32 in testing)" : "X-Air mixer (XR18, MR18)"

    /// The Mixer at `host`. Where the X32 switch isn't offered, it is asked the X-Air's way on the X-Air's port only,
    /// exactly as before. Where it is offered, whichever family answers there is used. An X32 switch still waiting
    /// for its Restore is also asked that way in any build, so an update can't leave it without one.
    private static func mixer(at host: String) -> any USBReturnControl {
        let endpoint = MixerEndpoint(host: host, port: xAirPort)
        if switchesX32 || DefaultsStore().load()?.change.inputBlocks != nil { return DetectingMixerDriver(endpoint: endpoint) }
        return XAirDriver(endpoint: endpoint)
    }

    init() {
        // Mixer Link stays off until a Mixer is set up (#32); an address saved before then is kept.
        let address = UserDefaults.standard.string(forKey: Self.addressKey) ?? ""
        self.address = address
        let session = SwitchSession(host: address.isEmpty ? nil : address, store: DefaultsStore()) { host in
            Self.mixer(at: host)
        }
        session.switchesBlocks = Self.switchesX32
        self.session = session
        flow = StartFlow(session: session)
    }

    /// The Mixer sheet's inputs (#76), as last read; empty until read, or when the Mixer didn't answer.
    private(set) var inputs: [MixerInput] = []
    /// What the sheet says about its inputs: unreachable, or how the last change went.
    private(set) var inputsNote: String?
    private(set) var isBusyWithInputs = false
    /// The Mixer is an X32 or M32 (#104): it has no switch per input and no USB trims, so the sheet lists no inputs.
    private(set) var switchesInBlocks = false

    /// Reads the inputs afresh as the sheet opens, dropping the last change's note.
    func refreshInputs() async {
        inputsNote = nil
        await readInputs()
    }

    /// Reads each input's source, USB trim, AD gain and name for the Mixer sheet. Sends no writes.
    func readInputs() async {
        guard !address.isEmpty else { inputs = []; return }
        isBusyWithInputs = true
        defer { isBusyWithInputs = false }
        // Where the X32 switch is offered, see which family answers before anything is asked the X-Air's way. No
        // answer is read as an X-Air, as before.
        var isX32 = false
        if Self.switchesX32 {
            let answering = DetectingMixerDriver(endpoint: MixerEndpoint(host: address, port: Self.xAirPort))
            _ = try? await answering.identify()
            isX32 = answering.family == .x32
        }
        switchesInBlocks = isX32
        if isX32 {
            inputs = []
            inputsNote = SwitchWording.blocksOnly
            return
        }
        let mixer = XAirDriver(endpoint: MixerEndpoint(host: address, port: Self.xAirPort))
        guard let sources = try? await mixer.usbReturns(), let trims = try? await mixer.usbTrims() else {
            inputs = []
            inputsNote = "Couldn't reach the mixer at \(address). Join its network, then open this again."
            return
        }
        let names = (try? await mixer.sources(usbChannelCount: 18)) ?? []
        func name(_ routedFrom: String) -> String? {
            names.first(where: { $0.routedFrom == routedFrom }).flatMap { $0.hasMixerName && !$0.name.isEmpty ? $0.name : nil }
        }
        var read: [MixerInput] = []
        for channel in 1...16 {
            // Read only, to show: nothing here ever writes AD gain.
            let headamp = try? await mixer.headamp(ofChannel: channel)
            let gain: Double? = if let headamp { try? await mixer.gainDb(ofHeadamp: headamp) } else { nil }
            read.append(MixerInput(id: channel, label: "Ch \(channel)", name: name("ch:\(channel)"),
                                   onUSB: sources.channels[channel], trimDb: trims.channels[channel], adGainDb: gain))
        }
        // The aux return's AD gain is the aux line in's preamp (17).
        read.append(MixerInput(id: MixerInput.auxReturn, label: "Aux", name: name("aux"), onUSB: sources.auxReturn,
                               trimDb: trims.auxReturn, adGainDb: try? await mixer.gainDb(ofHeadamp: 17)))
        inputs = read
    }

    /// Puts one input (1-16, or `MixerInput.auxReturn`) on USB or its preamp, saved for Restore.
    func setSource(of input: Int, toUSB: Bool) async {
        await changeInputs(input == MixerInput.auxReturn ? USBReturnRouting(auxReturn: toUSB) : USBReturnRouting(channels: [input: toUSB]))
    }

    /// "All to USB" and "All to AD".
    func setAllSources(toUSB: Bool) async {
        await changeInputs(MixerSwitch.allInputs(onUSB: toUSB))
    }

    /// "Set all USB trims to 0 dB": only the USB trims, saved for Restore.
    func setAllUSBTrimsToZero() async {
        guard !isBusyWithInputs else { return }
        isBusyWithInputs = true
        let result = await session.setAllUSBTrimsToZero()
        isBusyWithInputs = false
        await finishInputs(result)
    }

    private func changeInputs(_ wanted: USBReturnRouting) async {
        guard !isBusyWithInputs else { return }
        isBusyWithInputs = true
        let result = await session.setSources(wanted)
        isBusyWithInputs = false
        await finishInputs(result)
    }

    private func finishInputs(_ result: SwitchResult?) async {
        inputsNote = switch result {
        case .notConfirmed(let off): "\(off.summary) didn't switch. Check them on the mixer."
        case .trimsNotConfirmed(let off): "\(Self.trimSummary(off)) didn't change. Check them on the mixer."
        case .unreachable: "Couldn't reach the mixer at \(address). Join its network, then try again."
        case .otherMixerPending(let other): SwitchSession.otherMixerNote(other)
        case .restoreFirst: SwitchWording.restoreFirst
        case .blocksOnly: SwitchWording.blocksOnly
        case .confirmed, nil: nil
        }
        if result != .unreachable { await readInputs() }
    }

    /// Puts back what the last switch changed, exactly as it was read.
    func restore() async {
        guard let pending, !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }
        message = nil
        // Not confirmed or unreachable: the session keeps the offer, with the reason in `restoreProblem`.
        if await session.restore() == .confirmed {
            let summary = pending.change.summary
            let plural = ChannelWording.isPlural(summary)
            message = summary == "Nothing" || !pending.trimChange.isEmpty
                ? "The inputs and USB trims are back as they were."  // the Mixer sheet's changes (#76)
                : "\(summary) \(plural ? "are" : "is") back on \(plural ? "their" : "its") inputs."
        }
    }

    /// Forgets a pending restore without sending anything (the operator put the inputs back themselves).
    func forgetPending() {
        session.forget()
    }

    func findMixers() async {
        guard let network = ScanRange.currentNetwork() else {
            searchMessage = "Join the mixer's Wi-Fi or network first."
            return
        }
        searchMessage = nil
        isSearching = true
        defer { isSearching = false }
        // The X32's port is asked only where its switch is offered (#104).
        let ports = Self.switchesX32 ? [Self.xAirPort, Self.x32Port] : [Self.xAirPort]
        found = await MixerScanner.scan(hosts: network.hosts, ports: ports)
        let nobody = Self.switchesX32 ? "No mixer answered on this network." : "No X-Air mixer answered on this network."
        searchMessage = found.isEmpty ? nobody : nil
    }
}

/// One row of the Mixer sheet (#76): an input channel (1-16) or the aux return.
struct MixerInput: Identifiable, Equatable {
    static let auxReturn = 17
    let id: Int
    let label: String
    let name: String?
    /// Nil when the Mixer didn't answer for it.
    let onUSB: Bool?
    let trimDb: Double?
    /// Shown only: never written.
    let adGainDb: Double?
}

/// The pending switch in UserDefaults, under the same key and JSON form as before #34.
private struct DefaultsStore: PendingSwitchStore {
    private static let key = "pendingRestore"

    func load() -> PendingSwitch? {
        UserDefaults.standard.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(PendingSwitch.self, from: $0) }
    }

    func save(_ pending: PendingSwitch) {
        if let data = try? JSONEncoder().encode(pending) { UserDefaults.standard.set(data, forKey: Self.key) }
    }

    func clear() { UserDefaults.standard.removeObject(forKey: Self.key) }
}
