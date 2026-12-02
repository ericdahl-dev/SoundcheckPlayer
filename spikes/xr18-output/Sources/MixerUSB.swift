import Foundation
import Network
import Observation

/// Flips the XR18's inputs to their USB returns and back, over OSC (UDP 10024) on the mixer's network.
/// Each channel's "USB" switch is `/ch/NN/preamp/rtnsw` (1: the channel takes USB return NN instead of its preamp);
/// the aux line in's is `/rtn/aux/preamp/rtnsw`. "To USB" first reads every switch, so "Restore" puts back exactly
/// what was there.
@MainActor @Observable
final class MixerUSB {
    /// 192.168.1.1 when the iPhone is on the XR18's own Wi-Fi (access point mode, the default).
    var host = "192.168.1.1"
    private(set) var status = "Not connected"
    private(set) var busy = false
    /// The switches as they were before "To USB", by OSC address; nil until read.
    private(set) var saved: [String: Int32]?

    static let addresses = (1...16).map { String(format: "/ch/%02d/preamp/rtnsw", $0) } + ["/rtn/aux/preamp/rtnsw"]

    func allToUSB() async {
        await run("To USB") { osc in
            if self.saved == nil { self.saved = try await self.readAll(osc) }
            let found = self.saved ?? [:]
            for address in Self.addresses where found[address] != nil { try await osc.set(address, 1) }
            return try await self.check(osc, found, expect: { _ in 1 })
        }
    }

    func restore() async {
        guard let saved else { status = "Nothing saved to restore: press All inputs to USB first"; return }
        await run("Restore") { osc in
            for (address, value) in saved { try await osc.set(address, value) }
            let result = try await self.check(osc, saved, expect: { saved[$0] ?? 0 })
            self.saved = nil
            return result
        }
    }

    func readOnly() async {
        await run("Read") { osc in
            let now = try await self.readAll(osc)
            let on = Self.addresses.filter { (now[$0] ?? 0) != 0 }.map(Self.label)
            return (on.isEmpty ? "No input takes USB" : "Taking USB: " + on.joined(separator: " ")) + self.missing(now)
        }
    }

    /// Every switch that answers. Throws only if none does (wrong address, or not on the mixer's network).
    private func readAll(_ osc: XAirOSC) async throws -> [String: Int32] {
        var found: [String: Int32] = [:]
        for address in Self.addresses {
            if let value = try? await osc.int(at: address) { found[address] = value }
        }
        if found.isEmpty { throw OSCError.noReply(Self.addresses[0]) }
        return found
    }

    private func check(_ osc: XAirOSC, _ found: [String: Int32], expect: (String) -> Int32) async throws -> String {
        var wrong: [String] = []
        for address in Self.addresses where found[address] != nil {
            if try await osc.int(at: address) != expect(address) { wrong.append(Self.label(address)) }
        }
        return (wrong.isEmpty ? "Done, checked \(found.count)" : "Didn't take: " + wrong.joined(separator: " "))
            + missing(found)
    }

    private func missing(_ found: [String: Int32]) -> String {
        let gone = Self.addresses.filter { found[$0] == nil }.map(Self.label)
        return gone.isEmpty ? "" : "\nNo answer (left alone): " + gone.joined(separator: " ")
    }

    private func run(_ name: String, _ body: @MainActor (XAirOSC) async throws -> String) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        status = "\(name)…"
        let osc = XAirOSC(host: host)
        defer { osc.close() }
        do {
            status = "\(name): " + (try await body(osc))
        } catch {
            status = "\(name) failed: \(error)"
        }
    }

    static func label(_ address: String) -> String {
        address.hasPrefix("/rtn/aux") ? "Aux" : String(Int(address.dropFirst(4).prefix(2)) ?? 0)
    }
}

enum OSCError: Error, CustomStringConvertible {
    case noReply(String), badReply(String)
    var description: String {
        switch self {
        case .noReply(let a): "no reply for \(a) (is the iPhone on the mixer's network, and Local Network allowed?)"
        case .badReply(let a): "unexpected reply for \(a)"
        }
    }
}

/// A minimal OSC client: int queries and int sets, one at a time. One receive loop files every reply in `inbox`.
final class XAirOSC: @unchecked Sendable {
    private let connection: NWConnection
    private let lock = NSLock()
    private var inbox: [(String, Int32)] = []

    init(host: String) {
        connection = NWConnection(host: NWEndpoint.Host(host), port: 10024, using: .udp)
        connection.start(queue: .global())
        receiveLoop()
    }

    func close() { connection.cancel() }

    func set(_ address: String, _ value: Int32) async throws {
        try await send(Self.message(address, value))
    }

    func int(at address: String) async throws -> Int32 {
        for _ in 0..<3 {
            take(address)
            try await send(Self.message(address, nil))
            for _ in 0..<25 {
                try await Task.sleep(for: .milliseconds(20))
                if let value = take(address) { return value }
            }
        }
        throw OSCError.noReply(address)
    }

    /// The newest reply for `address`, removing every reply for it.
    @discardableResult private func take(_ address: String) -> Int32? {
        lock.lock(); defer { lock.unlock() }
        let value = inbox.last { $0.0 == address }?.1
        inbox.removeAll { $0.0 == address }
        return value
    }

    private func receiveLoop() {
        connection.receiveMessage { [weak self] data, _, _, error in
            guard let self, error == nil else { return }
            if let data, let reply = Self.parse(data) {
                self.lock.lock(); self.inbox.append(reply); self.lock.unlock()
            }
            self.receiveLoop()
        }
    }

    private func send(_ data: Data) async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error { done.resume(throwing: error) } else { done.resume() }
            })
        }
    }

    static func message(_ address: String, _ value: Int32?) -> Data {
        var data = padded(address)
        data += padded(value == nil ? "," : ",i")
        if let value { withUnsafeBytes(of: value.bigEndian) { data += $0 } }
        return data
    }

    static func parse(_ data: Data) -> (String, Int32)? {
        let bytes = [UInt8](data)
        guard let end = bytes.firstIndex(of: 0) else { return nil }
        let address = String(decoding: bytes[..<end], as: UTF8.self)
        var at = (end + 4) & ~3
        guard at + 4 <= bytes.count, bytes[at] == UInt8(ascii: ","), bytes[at + 1] == UInt8(ascii: "i") else { return nil }
        at += 4
        guard at + 4 <= bytes.count else { return nil }
        let value = bytes[at..<at + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        return (address, Int32(bitPattern: value))
    }

    private static func padded(_ text: String) -> Data {
        var data = Data(text.utf8)
        data.append(0)
        while data.count % 4 != 0 { data.append(0) }
        return data
    }
}
