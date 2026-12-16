#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

@testable import MixerSwitch

/// The USB Channels the routing chip names for each saved switch: only what the Mixer had confirmed when it was saved.
private let chip: [String: [Int]] = [
    "X-Air, saved before the write: nothing confirmed": [],
    "X-Air, all confirmed": [1, 2, 4, 17, 18],
    "X-Air, channel 4 and the aux return unconfirmed": [1, 2],
    "X-Air, confirmed, with USB trims set to 0 dB": [1, 2, 4, 17, 18],
    "X-Air, USB trims only": [],
    "X-Air, the Mixer sheet's All to AD": [],
    "X32, saved before the write: nothing confirmed": [],
    "X32, all confirmed": Array(1...16),
    "X32, block 9-16 unconfirmed": Array(1...8),
    "X32 on its Play table": Array(1...8),
    // Saved before the app kept what the Mixer confirmed: shown as it was then, all of it on USB.
    "X-Air with trims, from before 'unconfirmed' (#136)": [1, 2, 4, 17, 18],
    "X32, from before 'unconfirmed' (#136)": Array(1...16),
    "X-Air, from before trims (#76)": [1, 2, 4, 17, 18],
]

extension SavedSwitch {
    /// An in-memory Mixer as this switch left it: what was read, with the change written.
    func mixerAsSwitched() -> InMemoryMixer {
        if let blocks = read.inputBlocks, let changed = change.inputBlocks {
            let banks = (0..<4).map { changed.banks[$0] ?? blocks.banks[$0] ?? $0 }
            return .x32(banks: banks, table: changed.table)
        }
        var sources = read
        for (channel, on) in change.channels { sources.channels[channel] = on }
        if let aux = change.auxReturn { sources.auxReturn = aux }
        var trims = readTrims
        for (channel, db) in trimChange.channels { trims.channels[channel] = db }
        if let aux = trimChange.auxReturn { trims.auxReturn = aux }
        return .xAir(sources: sources, trims: trims)
    }
}

/// The hard requirement of #121: a switch waiting for its Restore when the app is updated is still offered, and its
/// Restore still puts the Mixer back. Against ShowKit's in-memory Mixer, not a real one.
@MainActor
@Suite("A pending switch saved by the build before the Input Switch module still loads and restores (#121)")
struct SavedByMainRestoreTests {
    @Test("Saved under the app's key by main, it loads through the new store, names the same USB Channels, and Restore puts the Mixer back",
          arguments: SavedByMain.all + SavedByMain.older)
    func loadsAndRestores(_ saved: SavedSwitch) async throws {
        let suite = "SavedByMainRestoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        // As main left it: the JSON, under the key written out here on purpose.
        defaults.set(saved.data, forKey: "pendingRestore")

        let mixer = saved.mixerAsSwitched()
        let inputSwitch = InputSwitch(host: saved.host, store: PendingRestoreStore(defaults: defaults), pause: .zero) { _ in mixer }
        let pending = try #require(inputSwitch.pending, "the saved switch is offered for Restore")
        #expect(pending.host == saved.host)
        #expect(pending.read == saved.read && pending.change == saved.change)
        #expect(pending.readTrims == saved.readTrims && pending.trimChange == saved.trimChange)
        #expect(pending.unconfirmed == saved.unconfirmed)
        #expect(pending.confirmedUSBChannels == chip[saved.name], "the routing chip")

        #expect(await inputSwitch.restore() == .confirmed)
        if let blocks = saved.read.inputBlocks {
            #expect(await mixer.banks(blocks.table) == (0..<4).map { blocks.banks[$0] ?? -1 })
            #expect(await mixer.banks(blocks.table == .record ? .play : .record) == [0, 1, 2, 3], "the other table was never written")
        } else {
            // Every input and trim the switch touched is as it was read; the others were never written.
            let sources = try await mixer.usbReturns()
            for channel in saved.change.channels.keys { #expect(sources.channels[channel] == saved.read.channels[channel], "channel \(channel)") }
            if saved.change.auxReturn != nil { #expect(sources.auxReturn == saved.read.auxReturn) }
            let trims = try await mixer.usbTrims()
            for channel in saved.trimChange.channels.keys { #expect(trims.channels[channel] == saved.readTrims.channels[channel], "trim \(channel)") }
            if saved.trimChange.auxReturn != nil { #expect(trims.auxReturn == saved.readTrims.auxReturn) }
            let untouched = Set(1...16).subtracting(saved.change.channels.keys)
            for channel in untouched { #expect(sources.channels[channel] == (saved.read.channels[channel] ?? false), "channel \(channel) untouched") }
        }
        #expect(inputSwitch.pending == nil)
        #expect(defaults.data(forKey: "pendingRestore") == nil, "cleared once the Mixer reads back as it was")
    }

    @Test("A Restore that can't reach the Mixer keeps main's saved switch as it was, for the next try")
    func keptWhenUnreachable() async throws {
        let saved = SavedByMain.all[1]
        let store = InMemoryInputSwitchStore(saved.data)
        let mixer = saved.mixerAsSwitched()
        await mixer.stopAnswering()
        let inputSwitch = InputSwitch(host: saved.host, store: store, pause: .zero) { _ in mixer }
        #expect(await inputSwitch.restore() == .unreachable(.noReply))
        #expect(store.stored == saved.data, "not a byte of it rewritten")
        await mixer.answerAgain()
        #expect(await inputSwitch.restore() == .confirmed)
        #expect(store.stored == nil)
    }

    @Test("The new store saves, loads and clears the bytes under the same key as before: pendingRestore")
    func sameKey() throws {
        let suite = "SavedByMainRestoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PendingRestoreStore(defaults: defaults)
        #expect(PendingRestoreStore.key == "pendingRestore")
        #expect(store.load() == nil)
        store.save(Data("record".utf8))
        #expect(defaults.data(forKey: "pendingRestore") == Data("record".utf8))
        #expect(store.load() == Data("record".utf8))
        store.clear()
        #expect(defaults.object(forKey: "pendingRestore") == nil)
    }

    @Test("A switch made through the module is saved under that key in the six names main reads")
    func savedInMainsNames() async throws {
        let suite = "SavedByMainRestoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let inputSwitch = InputSwitch(host: "192.168.1.1", store: PendingRestoreStore(defaults: defaults), pause: .zero) { _ in InMemoryMixer.xAir() }
        guard case .switchNeeded(let record) = await inputSwitch.plan(usbChannels: [1, 2]) else {
            Issue.record("two inputs need switching")
            return
        }
        #expect(await inputSwitch.apply(record) == .confirmed)
        let data = try #require(defaults.data(forKey: "pendingRestore"))
        let names = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any]).keys.sorted()
        #expect(names == ["change", "host", "read", "readTrims", "trimChange", "unconfirmed"])
    }
}
#endif
