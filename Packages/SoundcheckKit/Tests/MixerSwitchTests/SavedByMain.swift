#if canImport(MixerLink)
import Foundation
import MixerLink
import Testing

/// One pending switch as the app saved it before the Input Switch module (#121): what it held, and its bytes.
struct SavedSwitch: Sendable, CustomTestStringConvertible {
    var name: String
    var host: String
    var read: USBReturnRouting
    var change: USBReturnRouting
    var readTrims = USBReturnTrims()
    var trimChange = USBReturnTrims()
    var unconfirmed = USBReturnRouting()
    /// The JSON saved in UserDefaults under "pendingRestore".
    var json: String

    var testDescription: String { name }
    var data: Data { Data(json.utf8) }
}

/// Pending switches as main saved them at d35c880, the commit before the Input Switch module replaced `PendingSwitch`
/// (#121). Each `json` is that commit's `PendingSwitch`, built from the values beside it and encoded with
/// `JSONEncoder` and sorted keys; `SavedByMainEncodingTests` checked that, byte for byte, while the type was still
/// here. The app itself saved with unsorted keys, so a device's bytes hold the same names and values in another
/// order. None of these was read out of a device's UserDefaults.
enum SavedByMain {
    static let onPreamps = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, false) }), auxReturn: false)

    /// An X-Air as read before a switch: channel 3 was on USB already.
    static var xAirRead: USBReturnRouting {
        var read = onPreamps
        read.channels[3] = true
        return read
    }

    /// A Take on USB Channels 1-4 and 17-18: channels 1, 2 and 4 and the aux return switch.
    static let xAirChange = USBReturnRouting(channels: [1: true, 2: true, 4: true], auxReturn: true)

    /// An X-Air's USB trims as read: channel 1 at -6 dB, channel 7 at +4.5 dB, the aux return at -18 dB.
    static var xAirTrims: USBReturnTrims {
        var trims = USBReturnTrims(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, 0.0) }), auxReturn: -18)
        trims.channels[1] = -6
        trims.channels[7] = 4.5
        return trims
    }

    static let trimsToZero = USBReturnTrims(channels: [1: 0, 7: 0], auxReturn: 0)

    /// What an X32 or M32 reads with `banks` in `table`.
    static func x32Read(_ banks: [Int], table: X32InputBlocks.Table = .record) -> USBReturnRouting {
        let blocks = X32InputBlocks(table: table, banks: Dictionary(uniqueKeysWithValues: banks.enumerated().map { ($0.offset, $0.element) }))
        return USBReturnRouting(channels: blocks.inputsOnUSB, inputBlocks: blocks)
    }

    /// An X32 with a stage box on AES50 A for inputs 1-16 (banks 4 and 5).
    static let x32Read = x32Read([4, 5, 2, 3])
    /// A Take on USB Channels 1-12: inputs 1-16 switch, two whole blocks.
    static let x32Change = x32Read.switchingOn(usbChannels: Set(1...12))
    static let oneToSixteen = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (1...16).map { ($0, true) }))
    static let nineToSixteen = USBReturnRouting(channels: Dictionary(uniqueKeysWithValues: (9...16).map { ($0, true) }))

    /// Saved by main's own type, with `unconfirmed` (since #136).
    static let all: [SavedSwitch] = [
        SavedSwitch(name: "X-Air, saved before the write: nothing confirmed", host: "192.168.1.1", read: xAirRead, change: xAirChange,
                    unconfirmed: xAirChange, json: #"{"change":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}}}"#),
        SavedSwitch(name: "X-Air, all confirmed", host: "192.168.1.1", read: xAirRead, change: xAirChange,
                    json: #"{"change":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"channels":{}}}"#),
        SavedSwitch(name: "X-Air, channel 4 and the aux return unconfirmed", host: "192.168.1.1", read: xAirRead, change: xAirChange,
                    unconfirmed: USBReturnRouting(channels: [4: true], auxReturn: true), json: #"{"change":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"auxReturn":true,"channels":{"4":true}}}"#),
        SavedSwitch(name: "X-Air, confirmed, with USB trims set to 0 dB", host: "192.168.1.1", read: xAirRead, change: xAirChange,
                    readTrims: xAirTrims, trimChange: trimsToZero, json: #"{"change":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}},"readTrims":{"auxReturn":-18,"channels":{"1":-6,"10":0,"11":0,"12":0,"13":0,"14":0,"15":0,"16":0,"2":0,"3":0,"4":0,"5":0,"6":0,"7":4.5,"8":0,"9":0}},"trimChange":{"auxReturn":0,"channels":{"1":0,"7":0}},"unconfirmed":{"channels":{}}}"#),
        SavedSwitch(name: "X-Air, USB trims only", host: "192.168.1.1", read: USBReturnRouting(), change: USBReturnRouting(),
                    readTrims: xAirTrims, trimChange: trimsToZero, json: #"{"change":{"channels":{}},"host":"192.168.1.1","read":{"channels":{}},"readTrims":{"auxReturn":-18,"channels":{"1":-6,"10":0,"11":0,"12":0,"13":0,"14":0,"15":0,"16":0,"2":0,"3":0,"4":0,"5":0,"6":0,"7":4.5,"8":0,"9":0}},"trimChange":{"auxReturn":0,"channels":{"1":0,"7":0}},"unconfirmed":{"channels":{}}}"#),
        SavedSwitch(name: "X-Air, the Mixer sheet's All to AD", host: "192.168.1.1", read: xAirRead,
                    change: USBReturnRouting(channels: [3: false]), json: #"{"change":{"channels":{"3":false}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"channels":{}}}"#),
        SavedSwitch(name: "X32, saved before the write: nothing confirmed", host: "10.0.0.5", read: x32Read, change: x32Change,
                    unconfirmed: oneToSixteen, json: #"{"change":{"channels":{"1":true,"10":true,"11":true,"12":true,"13":true,"14":true,"15":true,"16":true,"2":true,"3":true,"4":true,"5":true,"6":true,"7":true,"8":true,"9":true},"inputBlocks":{"banks":{"0":16,"1":17},"table":"IN"}},"host":"10.0.0.5","read":{"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"17":false,"18":false,"19":false,"2":false,"20":false,"21":false,"22":false,"23":false,"24":false,"25":false,"26":false,"27":false,"28":false,"29":false,"3":false,"30":false,"31":false,"32":false,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false},"inputBlocks":{"banks":{"0":4,"1":5,"2":2,"3":3},"table":"IN"}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"channels":{"1":true,"10":true,"11":true,"12":true,"13":true,"14":true,"15":true,"16":true,"2":true,"3":true,"4":true,"5":true,"6":true,"7":true,"8":true,"9":true}}}"#),
        SavedSwitch(name: "X32, all confirmed", host: "10.0.0.5", read: x32Read, change: x32Change,
                    json: #"{"change":{"channels":{"1":true,"10":true,"11":true,"12":true,"13":true,"14":true,"15":true,"16":true,"2":true,"3":true,"4":true,"5":true,"6":true,"7":true,"8":true,"9":true},"inputBlocks":{"banks":{"0":16,"1":17},"table":"IN"}},"host":"10.0.0.5","read":{"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"17":false,"18":false,"19":false,"2":false,"20":false,"21":false,"22":false,"23":false,"24":false,"25":false,"26":false,"27":false,"28":false,"29":false,"3":false,"30":false,"31":false,"32":false,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false},"inputBlocks":{"banks":{"0":4,"1":5,"2":2,"3":3},"table":"IN"}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"channels":{}}}"#),
        SavedSwitch(name: "X32, block 9-16 unconfirmed", host: "10.0.0.5", read: x32Read, change: x32Change,
                    unconfirmed: nineToSixteen, json: #"{"change":{"channels":{"1":true,"10":true,"11":true,"12":true,"13":true,"14":true,"15":true,"16":true,"2":true,"3":true,"4":true,"5":true,"6":true,"7":true,"8":true,"9":true},"inputBlocks":{"banks":{"0":16,"1":17},"table":"IN"}},"host":"10.0.0.5","read":{"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"17":false,"18":false,"19":false,"2":false,"20":false,"21":false,"22":false,"23":false,"24":false,"25":false,"26":false,"27":false,"28":false,"29":false,"3":false,"30":false,"31":false,"32":false,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false},"inputBlocks":{"banks":{"0":4,"1":5,"2":2,"3":3},"table":"IN"}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"channels":{"10":true,"11":true,"12":true,"13":true,"14":true,"15":true,"16":true,"9":true}}}"#),
        SavedSwitch(name: "X32 on its Play table", host: "10.0.0.5", read: x32Read([0, 1, 2, 3], table: .play),
                    change: x32Read([0, 1, 2, 3], table: .play).switchingOn(usbChannels: [1]), json: #"{"change":{"channels":{"1":true,"2":true,"3":true,"4":true,"5":true,"6":true,"7":true,"8":true},"inputBlocks":{"banks":{"0":16},"table":"PLAY"}},"host":"10.0.0.5","read":{"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"17":false,"18":false,"19":false,"2":false,"20":false,"21":false,"22":false,"23":false,"24":false,"25":false,"26":false,"27":false,"28":false,"29":false,"3":false,"30":false,"31":false,"32":false,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false},"inputBlocks":{"banks":{"0":0,"1":1,"2":2,"3":3},"table":"PLAY"}},"readTrims":{"channels":{}},"trimChange":{"channels":{}},"unconfirmed":{"channels":{}}}"#),
    ]

    /// The stored forms of earlier builds, which main still loads. Main's type can't write them any more, so each was
    /// encoded from a struct with only the names that build stored (`SavedByMainEncodingTests`).
    static let older: [SavedSwitch] = [
        // Before #136 there was no `unconfirmed`.
        SavedSwitch(name: "X-Air with trims, from before 'unconfirmed' (#136)", host: "192.168.1.1", read: xAirRead, change: xAirChange,
                    readTrims: xAirTrims, trimChange: trimsToZero, json: #"{"change":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}},"readTrims":{"auxReturn":-18,"channels":{"1":-6,"10":0,"11":0,"12":0,"13":0,"14":0,"15":0,"16":0,"2":0,"3":0,"4":0,"5":0,"6":0,"7":4.5,"8":0,"9":0}},"trimChange":{"auxReturn":0,"channels":{"1":0,"7":0}}}"#),
        SavedSwitch(name: "X32, from before 'unconfirmed' (#136)", host: "10.0.0.5", read: x32Read, change: x32Change,
                    json: #"{"change":{"channels":{"1":true,"10":true,"11":true,"12":true,"13":true,"14":true,"15":true,"16":true,"2":true,"3":true,"4":true,"5":true,"6":true,"7":true,"8":true,"9":true},"inputBlocks":{"banks":{"0":16,"1":17},"table":"IN"}},"host":"10.0.0.5","read":{"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"17":false,"18":false,"19":false,"2":false,"20":false,"21":false,"22":false,"23":false,"24":false,"25":false,"26":false,"27":false,"28":false,"29":false,"3":false,"30":false,"31":false,"32":false,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false},"inputBlocks":{"banks":{"0":4,"1":5,"2":2,"3":3},"table":"IN"}},"readTrims":{"channels":{}},"trimChange":{"channels":{}}}"#),
        // Before #76 there were no trims either.
        SavedSwitch(name: "X-Air, from before trims (#76)", host: "192.168.1.1", read: xAirRead, change: xAirChange,
                    json: #"{"change":{"auxReturn":true,"channels":{"1":true,"2":true,"4":true}},"host":"192.168.1.1","read":{"auxReturn":false,"channels":{"1":false,"10":false,"11":false,"12":false,"13":false,"14":false,"15":false,"16":false,"2":false,"3":true,"4":false,"5":false,"6":false,"7":false,"8":false,"9":false}}}"#),
    ]
}
#endif
