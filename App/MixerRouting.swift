import Foundation
import MixerLink
import MixerSwitch
import Observation

/// Switching the Mixer's inputs to USB for playback, and putting them back (#8). X-Air mixers (XR18, MR18) for now.
///
/// Nothing is sent before the operator agrees. The switch itself, saved and confirmed, is MixerSwitch's SwitchSession
/// (#34); this keeps the address, Find Mixers and the wording.
@MainActor
@Observable
final class MixerRouting {
    /// What a switch changed, kept until it's restored. Same stored form as before MixerSwitch.
    typealias Pending = PendingSwitch

    enum Plan: Equatable {
        /// No Mixer address: nothing was sent. The note lists the USB returns to set by hand (#9).
        case notSetUp(String?)
        /// The Mixer couldn't be read; play without switching, or fix the address.
        case unreachable(String)
        /// Every input the Take needs is on USB already.
        case nothingToSwitch
        case switchNeeded(read: USBReturnRouting, change: USBReturnRouting)
    }

    var address: String {
        didSet {
            UserDefaults.standard.set(address, forKey: Self.addressKey)
            session.host = address.isEmpty ? nil : address
        }
    }
    var pending: Pending? { session.pending }
    private let session: SwitchSession
    private(set) var found: [FoundMixer] = []
    private(set) var isSearching = false
    /// How the last switch or restore went.
    private(set) var message: String?
    /// How the last Find mixers went, kept apart from switch results.
    private(set) var searchMessage: String?
    /// Why the last restore didn't go through, shown on the restore banner until it does.
    private(set) var restoreProblem: String?
    private(set) var isRestoring = false

    private static let addressKey = "mixerAddress"
    /// The XR18's own Wi-Fi access point.
    static let xr18WiFi = "192.168.1.1"
    /// X-Air mixers listen for OSC on UDP 10024.
    static let xAirPort: UInt16 = 10024

    init() {
        let address = UserDefaults.standard.string(forKey: Self.addressKey) ?? Self.xr18WiFi
        self.address = address
        session = SwitchSession(host: address.isEmpty ? nil : address, store: DefaultsStore()) { host in
            XAirDriver(endpoint: MixerEndpoint(host: host, port: Self.xAirPort))
        }
    }

    /// Reads the Mixer and works out what playing `stems` (each Stem's USB Channels) would switch.
    func plan(stems: [[Int]]) async -> Plan {
        switch await session.plan(usbChannels: Set(stems.flatMap { $0 })) {
        case .notSetUp: .notSetUp(session.handSetReturns(stems: stems)?.note)
        case .unreachable: .unreachable("No mixer answered at \(address).")
        case .nothingToSwitch: .nothingToSwitch
        case .switchNeeded(let read, let change): .switchNeeded(read: read, change: change)
        }
    }

    /// Saves what will change, then switches. Only after the operator agreed.
    func apply(read: USBReturnRouting, change: USBReturnRouting) async {
        message = nil
        restoreProblem = nil
        switch await session.apply(Pending(host: address, read: read, change: change)) {
        case .confirmed:
            message = "Switched \(change.summary.lowercasedFirst) to USB."
        case .notConfirmed(let off):
            message = "\(off.summary) didn't switch to USB. Check them on the mixer."
        case .unreachable:
            message = "The mixer stopped answering, so the switch isn't confirmed. Check the inputs on the mixer."
        }
    }

    /// Puts back what the last switch changed, exactly as it was read.
    func restore() async {
        guard let pending, !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }
        message = nil
        switch await session.restore() {
        case nil:
            break
        case .confirmed:
            let summary = pending.change.summary
            let plural = summary.hasPrefix("Channels") || summary.contains(" and ")
            message = "\(summary) \(plural ? "are" : "is") back on \(plural ? "their" : "its") inputs."
            restoreProblem = nil
        case .notConfirmed(let off):
            // The Mixer answered but these didn't change: keep the offer.
            restoreProblem = "\(off.summary) didn't go back. Check the mixer, then press Restore again."
        case .unreachable:
            restoreProblem = "Couldn't reach the mixer at \(pending.host). Join its network, then press Restore again."
        }
    }

    /// Forgets a pending restore without sending anything (the operator put the inputs back themselves).
    func forgetPending() {
        restoreProblem = nil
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

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
