import Foundation
import MixerLink
import MixerSwitch
import Observation

/// Switching the Mixer's inputs to USB for playback, and putting them back (#8). X-Air mixers (XR18, MR18) for now.
///
/// Nothing is sent before the operator agrees. What was read and what was changed are saved before anything is
/// written, so a restore is offered after playback and again at the next launch, even after a crash. Every switch and
/// restore is confirmed by reading the Mixer back (MixerSwitch): the restore offer goes away only when the Mixer reads
/// back as it was.
@MainActor
@Observable
final class MixerRouting {
    /// What a switch changed, kept until it's restored. Same stored form as before MixerSwitch.
    typealias Pending = PendingSwitch

    enum Plan: Equatable {
        /// The Mixer couldn't be read; play without switching, or fix the address.
        case unreachable(String)
        /// Every input the Take needs is on USB already.
        case nothingToSwitch
        case switchNeeded(read: USBReturnRouting, change: USBReturnRouting)
    }

    var address: String {
        didSet { UserDefaults.standard.set(address, forKey: Self.addressKey) }
    }
    private(set) var pending: Pending?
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
    private static let pendingKey = "pendingRestore"
    /// The XR18's own Wi-Fi access point.
    static let xr18WiFi = "192.168.1.1"
    /// X-Air mixers listen for OSC on UDP 10024.
    static let xAirPort: UInt16 = 10024

    init() {
        address = UserDefaults.standard.string(forKey: Self.addressKey) ?? Self.xr18WiFi
        pending = UserDefaults.standard.data(forKey: Self.pendingKey).flatMap { try? JSONDecoder().decode(Pending.self, from: $0) }
    }

    private func driver(_ host: String) -> XAirDriver {
        XAirDriver(endpoint: MixerEndpoint(host: host, port: Self.xAirPort))
    }

    /// Reads the Mixer and works out what playing `usbChannels` would switch.
    func plan(usbChannels: Set<Int>) async -> Plan {
        do {
            let read = try await driver(address).usbReturns()
            let change = read.switchingOn(usbChannels: usbChannels)
            return change.isEmpty ? .nothingToSwitch : .switchNeeded(read: read, change: change)
        } catch {
            return .unreachable("No mixer answered at \(address).")
        }
    }

    /// Saves what will change, then switches. Only after the operator agreed.
    func apply(read: USBReturnRouting, change: USBReturnRouting) async {
        save(Pending(host: address, read: read, change: change))
        message = nil
        restoreProblem = nil
        switch await MixerSwitch.apply(change, to: driver(address)) {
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
        switch await MixerSwitch.restore(pending, to: driver(pending.host)) {
        case .confirmed:
            let summary = pending.change.summary
            let plural = summary.hasPrefix("Channels") || summary.contains(" and ")
            message = "\(summary) \(plural ? "are" : "is") back on \(plural ? "their" : "its") inputs."
            restoreProblem = nil
            save(nil)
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
        save(nil)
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

    private func save(_ value: Pending?) {
        pending = value
        if let value, let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: Self.pendingKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.pendingKey)
        }
    }
}

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
