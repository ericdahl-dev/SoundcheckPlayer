#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// A pending switch as saved before #136: no `unconfirmed`.
private struct BeforeUnconfirmed: Codable {
    var host: String
    var read: USBReturnRouting
    var change: USBReturnRouting
    var readTrims: USBReturnTrims
    var trimChange: USBReturnTrims
}

/// A pending switch as saved before #76: no trims either.
private struct BeforeTrims: Codable {
    var host: String
    var read: USBReturnRouting
    var change: USBReturnRouting
}

private func sortedJSON(_ value: some Encodable) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    return String(decoding: try encoder.encode(value), as: UTF8.self)
}

/// Where the bytes in `SavedByMain` come from (#121): this app's own `PendingSwitch`, before the Input Switch module
/// replaces it. This file goes away with the type; the bytes stay, and must still load and Restore.
@Suite("The saved pending switches are what main's PendingSwitch encodes (#121)")
struct SavedByMainEncodingTests {
    @Test("Main's PendingSwitch encodes to exactly these bytes, and reads them back", arguments: SavedByMain.all)
    func encodedByMain(_ saved: SavedSwitch) throws {
        let pending = PendingSwitch(host: saved.host, read: saved.read, change: saved.change, readTrims: saved.readTrims,
                                    trimChange: saved.trimChange, unconfirmed: saved.unconfirmed)
        #expect(try sortedJSON(pending) == saved.json)
        #expect(try JSONDecoder().decode(PendingSwitch.self, from: saved.data) == pending)
    }

    @Test("The stored forms of earlier builds are these bytes, and main's PendingSwitch reads them", arguments: SavedByMain.older)
    func olderForms(_ saved: SavedSwitch) throws {
        let hasTrims = saved.json.contains("readTrims")
        let json = hasTrims
            ? try sortedJSON(BeforeUnconfirmed(host: saved.host, read: saved.read, change: saved.change, readTrims: saved.readTrims,
                                               trimChange: saved.trimChange))
            : try sortedJSON(BeforeTrims(host: saved.host, read: saved.read, change: saved.change))
        #expect(json == saved.json)
        let loaded = try JSONDecoder().decode(PendingSwitch.self, from: saved.data)
        #expect(loaded == PendingSwitch(host: saved.host, read: saved.read, change: saved.change, readTrims: saved.readTrims,
                                        trimChange: saved.trimChange))
    }
}
#endif
