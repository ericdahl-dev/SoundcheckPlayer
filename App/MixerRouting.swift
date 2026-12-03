import Foundation
import MixerLink
import MixerSwitch
import Observation
import StemFolder

/// Switching the Mixer's inputs to USB for playback, and putting them back (#8). X-Air mixers (XR18, MR18) for now.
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
        case .confirmed, nil: return nil
        }
    }
    private(set) var isRestoring = false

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

    init() {
        // Mixer Link stays off until a Mixer is set up (#32); an address saved before then is kept.
        let address = UserDefaults.standard.string(forKey: Self.addressKey) ?? ""
        self.address = address
        let session = SwitchSession(host: address.isEmpty ? nil : address, store: DefaultsStore()) { host in
            XAirDriver(endpoint: MixerEndpoint(host: host, port: Self.xAirPort))
        }
        self.session = session
        flow = StartFlow(session: session)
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
            message = "\(summary) \(plural ? "are" : "is") back on \(plural ? "their" : "its") inputs."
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
        found = await MixerScanner.scan(hosts: network.hosts, ports: [Self.xAirPort])
        searchMessage = found.isEmpty ? "No X-Air mixer answered on this network." : nil
    }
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
