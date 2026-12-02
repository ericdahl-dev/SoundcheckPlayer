import Foundation
import MixerLink
import Observation

/// Switching the Mixer's inputs to USB for playback, and putting them back (#8). X-Air mixers (XR18, MR18) for now.
///
/// Nothing is sent before the operator agrees. What was read and what was changed are saved before anything is
/// written, so a restore is offered after playback and again at the next launch, even after a crash.
@MainActor
@Observable
final class MixerRouting {
    /// What a switch changed, kept until it's restored.
    struct Pending: Codable, Equatable {
        var host: String
        var read: USBReturnRouting
        var change: USBReturnRouting
    }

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
    private(set) var message: String?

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
            return .unreachable("The mixer at \(address) didn't answer: \(error).")
        }
    }

    /// Saves what will change, then switches. Only after the operator agreed.
    func apply(read: USBReturnRouting, change: USBReturnRouting) async {
        save(Pending(host: address, read: read, change: change))
        await driver(address).setUSBReturns(change)
        message = "Switched \(change.summary) to USB."
    }

    /// Puts back what the last switch changed, exactly as it was read.
    func restore() async {
        guard let pending else { return }
        await driver(pending.host).setUSBReturns(pending.read.restoring(pending.change))
        message = "Put \(pending.change.summary.lowercasedFirst) back."
        save(nil)
    }

    /// Forgets a pending restore without sending anything (the operator put the inputs back themselves).
    func forgetPending() { save(nil) }

    func findMixers() async {
        guard let network = MixerScanner.currentNetwork() else {
            message = "Join the mixer's Wi-Fi or network first."
            return
        }
        isSearching = true
        defer { isSearching = false }
        found = await MixerScanner.scan(hosts: network.hosts, ports: [Self.xAirPort])
        message = found.isEmpty ? "No X-Air mixer answered on this network." : nil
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
