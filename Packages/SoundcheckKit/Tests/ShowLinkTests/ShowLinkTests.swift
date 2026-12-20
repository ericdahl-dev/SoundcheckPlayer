import Foundation
import Testing

import ShowLink

/// The shared test vectors from the Show identifier contract. ShowRecorder copies the same table into its builder's
/// tests, and the two repos are checked against each other, so copy it exactly:
///
/// | Folder name | URL |
/// |---|---|
/// | `2026-12-19 Show` | `soundcheckplayer://show?name=2026-12-19%20Show` |
/// | `2026-12-19 Bar & Grill #2?` | `soundcheckplayer://show?name=2026-12-19%20Bar%20%26%20Grill%20%232%3F` |
/// | `2026-12-19 Rock 🎸 Night` | `soundcheckplayer://show?name=2026-12-19%20Rock%20%F0%9F%8E%B8%20Night` |
/// | `2026-12-19 Café 100%` (NFC) | `soundcheckplayer://show?name=2026-12-19%20Caf%C3%A9%20100%25` |
/// | `2026-12-19 A+B Show 2` | `soundcheckplayer://show?name=2026-12-19%20A%2BB%20Show%202` |
/// | `2026-12-19 AC-DC` (typed "AC/DC") | `soundcheckplayer://show?name=2026-12-19%20AC-DC` |
///
/// The é is written as an escape below, so an editor can't turn it into NFD without a test noticing.
let sharedVectors: [(folder: String, url: String)] = [
    ("2026-12-19 Show", "soundcheckplayer://show?name=2026-12-19%20Show"),
    ("2026-12-19 Bar & Grill #2?", "soundcheckplayer://show?name=2026-12-19%20Bar%20%26%20Grill%20%232%3F"),
    ("2026-12-19 Rock \u{1F3B8} Night", "soundcheckplayer://show?name=2026-12-19%20Rock%20%F0%9F%8E%B8%20Night"),
    ("2026-12-19 Caf\u{E9} 100%", "soundcheckplayer://show?name=2026-12-19%20Caf%C3%A9%20100%25"),
    ("2026-12-19 A+B Show 2", "soundcheckplayer://show?name=2026-12-19%20A%2BB%20Show%202"),
    ("2026-12-19 AC-DC", "soundcheckplayer://show?name=2026-12-19%20AC-DC"),
]

/// The name a link asks for, as exact UTF-8 bytes. Swift's `==` treats NFC and NFD as equal, so only bytes show
/// whether the parser normalized.
private func nameBytes(_ request: ShowLinkRequest) -> [UInt8]? {
    if case .show(let name) = request { return Array(name.utf8) }
    return nil
}

private func link(_ name: String) -> String { "soundcheckplayer://show?name=\(name)" }

@Suite("Reading a Show link from ShowRecorder")
struct ShowLinkParseTests {
    @Test("Every shared vector reads as its exact folder name", arguments: sharedVectors)
    func sharedVector(vector: (folder: String, url: String)) {
        #expect(nameBytes(ShowLink.parse(vector.url)) == Array(vector.folder.utf8))
    }

    @Test("Every shared vector reads the same through URL as through its text", arguments: sharedVectors)
    func sharedVectorThroughURL(vector: (folder: String, url: String)) throws {
        let url = try #require(URL(string: vector.url))
        #expect(nameBytes(ShowLink.parse(url)) == Array(vector.folder.utf8))
    }

    @Test("The Café vector's é is the NFC bytes C3 A9")
    func cafeIsNFC() {
        #expect(Array("Caf\u{E9}".utf8) == [0x43, 0x61, 0x66, 0xC3, 0xA9])
        #expect(Array(sharedVectors[3].folder.utf8).contains([0xC3, 0xA9]))
    }

    // Encoding: decoded once.

    @Test("A literal + stays +, never a space")
    func plusStaysPlus() {
        #expect(ShowLink.parse(link("A+B")) == .show(name: "A+B"))
    }

    @Test("%2B decodes to +")
    func encodedPlus() {
        #expect(ShowLink.parse(link("A%2BB")) == .show(name: "A+B"))
    }

    @Test("%2F decodes to /, which no folder name has")
    func encodedSlash() {
        #expect(ShowLink.parse(link("a%2Fb")) == .malformed)
        #expect(ShowLink.parse(link("%2F")) == .malformed)
    }

    @Test("%252F decodes once, to the literal text %2F")
    func decodedOnce() {
        #expect(ShowLink.parse(link("a%252Fb")) == .show(name: "a%2Fb"))
        #expect(ShowLink.resolve(name: "a%2Fb", in: ["a/b", "a-b"]) == nil)
    }

    @Test("A bad escape is malformed", arguments: ["%ZZ", "a%", "a%2", "a%G1", "%%20"])
    func badEscape(name: String) {
        #expect(ShowLink.parse(link(name)) == .malformed)
    }

    /// The app gets a `URL`, not text, so this pins what `URL(string:)` does with a bad escape before the parser sees
    /// it. Observed on Linux (Swift 6.4.3) and expected on macOS 26, which share swift-foundation's URL parser:
    /// `URL(string:)` accepts the text and encodes the stray "%" as "%25", so `%ZZ` arrives as the literal name "%ZZ".
    /// That only fails to match a listed Show (not found), which is safe. The parser's own `.malformed` for `%ZZ`
    /// above covers a Foundation that passes the text through unchanged.
    @Test("A bad escape through URL(string:) arrives as the literal name, so it is not found rather than malformed")
    func badEscapeThroughURL() throws {
        let url = try #require(URL(string: link("%ZZ")))
        #expect(url.absoluteString == link("%25ZZ"))
        #expect(ShowLink.parse(url) == .show(name: "%ZZ"))
        #expect(ShowLink.resolve(name: "%ZZ", in: ["2026-12-19 Show"]) == nil)
    }

    @Test("A bad escape in a parameter we ignore is malformed too")
    func badEscapeElsewhere() {
        #expect(ShowLink.parse(link("x&source=%ZZ")) == .malformed)
    }

    @Test("Escapes that aren't UTF-8 are malformed", arguments: ["%FF", "Caf%E9", "%C3"])
    func notUTF8(name: String) {
        #expect(ShowLink.parse(link(name)) == .malformed)
    }

    @Test("Lowercase hex digits decode too")
    func lowercaseHex() {
        #expect(ShowLink.parse(link("Caf%c3%a9")) == .show(name: "Caf\u{E9}"))
    }

    // Scheme and host.

    @Test("Scheme and host are matched case-insensitively")
    func caseInsensitiveSchemeAndHost() {
        #expect(ShowLink.parse("SOUNDCHECKPLAYER://SHOW?name=x") == .show(name: "x"))
        #expect(ShowLink.parse("SoundcheckPlayer://Show?name=x") == .show(name: "x"))
    }

    @Test("Our scheme with no host only brings the app to the front",
          arguments: ["soundcheckplayer://", "soundcheckplayer:", "soundcheckplayer:show?name=x", "soundcheckplayer:///?name=x"])
    func noHost(link: String) {
        #expect(ShowLink.parse(link) == .foreground)
    }

    @Test("Our scheme with another host only brings the app to the front",
          arguments: ["soundcheckplayer://settings?x=1", "soundcheckplayer://shows?name=x", "soundcheckplayer://take?name=x",
                      "soundcheckplayer://showx/extra", "soundcheckplayer://show.x?name=x"])
    func otherHost(link: String) {
        #expect(ShowLink.parse(link) == .foreground)
    }

    @Test("Another scheme is malformed",
          arguments: ["https://show?name=x", "showrecorder://show?name=x", "soundcheckplayers://show?name=x",
                      "file:///show?name=x", "show?name=x", "", "://show?name=x"])
    func otherScheme(link: String) {
        #expect(ShowLink.parse(link) == .malformed)
    }

    @Test("A path after the host is malformed",
          arguments: ["soundcheckplayer://show/extra?name=x", "soundcheckplayer://show/../x?name=x",
                      "soundcheckplayer://show//?name=x"])
    func pathAfterHost(link: String) {
        #expect(ShowLink.parse(link) == .malformed)
    }

    @Test("An empty path or a single / is fine")
    func emptyPath() {
        #expect(ShowLink.parse("soundcheckplayer://show?name=x") == .show(name: "x"))
        #expect(ShowLink.parse("soundcheckplayer://show/?name=x") == .show(name: "x"))
    }

    @Test("A fragment is not part of the name")
    func fragment() {
        #expect(ShowLink.parse("soundcheckplayer://show?name=x#y") == .show(name: "x"))
    }

    // Query items.

    @Test("A missing name is malformed",
          arguments: ["soundcheckplayer://show", "soundcheckplayer://show?", "soundcheckplayer://show?source=sr",
                      "soundcheckplayer://show?Name=x", "soundcheckplayer://show?name", "soundcheckplayer://show?name=",
                      "soundcheckplayer://show?&&"])
    func missingName(link: String) {
        #expect(ShowLink.parse(link) == .malformed)
    }

    @Test("Two names are malformed, even when they agree",
          arguments: ["soundcheckplayer://show?name=x&name=y", "soundcheckplayer://show?name=x&name=x",
                      "soundcheckplayer://show?name=x&name"])
    func twoNames(link: String) {
        #expect(ShowLink.parse(link) == .malformed)
    }

    @Test("Other parameters are ignored, before or after the name")
    func otherParameters() {
        #expect(ShowLink.parse("soundcheckplayer://show?name=x&source=sr") == .show(name: "x"))
        #expect(ShowLink.parse("soundcheckplayer://show?id=7&name=x&") == .show(name: "x"))
        #expect(ShowLink.parse("soundcheckplayer://show?flag&name=x") == .show(name: "x"))
    }

    @Test("A combining mark after & or = can't hide it")
    func combiningMarkAfterDelimiter() {
        // Each of these would read as one Character with the mark. Links from a URL are ASCII, but the text overload
        // takes any string.
        #expect(ShowLink.parse("soundcheckplayer://show?name=x&\u{301}name=y") == .show(name: "x"))
        #expect(ShowLink.parse("soundcheckplayer://show?name=x&name=\u{301}y") == .malformed)
        #expect(ShowLink.parse("soundcheckplayer://show?\u{301}name=x") == .malformed)
    }

    @Test("An = inside the value belongs to the name")
    func equalsInValue() {
        #expect(ShowLink.parse(link("a=b")) == .show(name: "a=b"))
    }

    // Limits, with each side of each boundary.

    @Test("A name of 255 UTF-8 bytes is accepted, and 256 is malformed")
    func nameBytesLimit() {
        let at = String(repeating: "a", count: 255)
        #expect(ShowLink.parse(link(at)) == .show(name: at))
        #expect(ShowLink.parse(link(at + "a")) == .malformed)
    }

    @Test("The byte limit counts decoded UTF-8 bytes, not characters")
    func nameBytesLimitMultibyte() {
        // é is 2 bytes in NFC: 127 of them plus "a" is 255 bytes, 128 of them is 256.
        let at = String(repeating: "%C3%A9", count: 127) + "a"
        #expect(nameBytes(ShowLink.parse(link(at))) == Array((String(repeating: "\u{E9}", count: 127) + "a").utf8))
        #expect(ShowLink.parse(link(String(repeating: "%C3%A9", count: 128))) == .malformed)
    }

    @Test("A link of 2,048 characters is accepted, and 2,049 is malformed")
    func linkLengthLimit() {
        // The name stays short; an ignored parameter pads the link. Links are ASCII, so characters are UTF-8 bytes.
        let start = "soundcheckplayer://show?name=x&pad="
        let at = start + String(repeating: "p", count: 2048 - start.utf8.count)
        #expect(at.utf8.count == 2048)
        #expect(ShowLink.parse(at) == .show(name: "x"))
        #expect(ShowLink.parse(at + "p") == .malformed)
    }

    // Characters.

    @Test("Control characters are malformed",
          arguments: ["a%00b", "%00", "a%07b", "a%7Fb", "a%0Ab", "a%0Db", "a%09b", "a%C2%85b", "a%C2%9Fb"])
    func controlCharacters(name: String) {
        #expect(ShowLink.parse(link(name)) == .malformed)
    }

    @Test("Bidirectional controls and line or paragraph separators are malformed",
          arguments: ["a%E2%80%A8b", "a%E2%80%A9b", "a%E2%80%AAb", "a%E2%80%ABb", "a%E2%80%ACb", "a%E2%80%ADb",
                      "a%E2%80%AEb", "a%E2%81%A6b", "a%E2%81%A7b", "a%E2%81%A8b", "a%E2%81%A9b"])
    func bidiAndSeparators(name: String) {
        #expect(ShowLink.parse(link(name)) == .malformed)
    }

    @Test("Other format characters, such as a zero-width joiner in an emoji, are still accepted")
    func zeroWidthJoinerAccepted() {
        // A family emoji is joined by U+200D. Only the display strips format characters; the parser keeps them.
        #expect(ShowLink.parse(link("a%F0%9F%91%A9%E2%80%8D%F0%9F%91%A7b")) == .show(name: "a\u{1F469}\u{200D}\u{1F467}b"))
    }

    @Test("A name that starts with a dot is malformed", arguments: [".", "..", ".hidden", "%2E", "%2E%2E", "..%2Fx",
                                                                             ".%CC%81x"])
    func leadingDot(name: String) {
        #expect(ShowLink.parse(link(name)) == .malformed)
    }

    @Test("A dot later in the name is fine")
    func laterDot() {
        #expect(ShowLink.parse(link("v1.2")) == .show(name: "v1.2"))
        #expect(ShowLink.parse(link("x.")) == .show(name: "x."))
    }

    @Test("Characters a folder renamed outside ShowRecorder can have are accepted",
          arguments: [("a%3Ab", "a:b"), ("a%5Cb", "a\\b"), ("%20a", " a"), ("a%20", "a "), ("%20", " "),
                      ("100%25", "100%"), ("a%3Fb%23c%26d", "a?b#c&d"), ("a~b_c-d", "a~b_c-d")])
    func acceptedCharacters(encoded: String, name: String) {
        #expect(ShowLink.parse(link(encoded)) == .show(name: name))
    }

    // NFC.

    @Test("A link in NFD reads as NFC")
    func nfdLinkReadsAsNFC() {
        // e followed by the combining acute accent, U+0301.
        let request = ShowLink.parse(link("Cafe%CC%81"))
        #expect(nameBytes(request) == Array("Caf\u{E9}".utf8))
    }
}

@Suite("Matching a Show link only against Shows already listed")
struct ShowLinkResolveTests {
    @Test("Each shared vector finds its own folder among the others", arguments: sharedVectors)
    func sharedVector(vector: (folder: String, url: String)) throws {
        guard case .show(let name) = ShowLink.parse(vector.url) else {
            Issue.record("\(vector.url) didn't read as a Show")
            return
        }
        let listed = sharedVectors.map(\.folder)
        #expect(ShowLink.resolve(name: name, in: listed).map { Array($0.utf8) } == Array(vector.folder.utf8))
    }

    @Test("An NFD name in the link matches an NFC name listed")
    func nfdLinkMatchesNFCListed() {
        let nfd = "Cafe\u{301}"
        let nfc = "Caf\u{E9}"
        #expect(ShowLink.resolve(name: nfd, in: ["Other", nfc]).map { Array($0.utf8) } == Array(nfc.utf8))
    }

    @Test("An NFC name in the link matches an NFD name listed, and gives back the listed form")
    func nfcLinkMatchesNFDListed() {
        let nfd = "Cafe\u{301}"
        let nfc = "Caf\u{E9}"
        #expect(ShowLink.resolve(name: nfc, in: ["Other", nfd]).map { Array($0.utf8) } == Array(nfd.utf8))
    }

    @Test("When both forms are listed, the one with the link's exact bytes wins")
    func exactFormFirst() {
        let nfd = "Cafe\u{301}"
        let nfc = "Caf\u{E9}"
        #expect(ShowLink.resolve(name: nfc, in: [nfd, nfc]).map { Array($0.utf8) } == Array(nfc.utf8))
        #expect(ShowLink.resolve(name: nfd, in: [nfc, nfd]).map { Array($0.utf8) } == Array(nfd.utf8))
    }

    @Test("Case never folds: two Shows can differ only in case on a case-sensitive Drive")
    func noCaseFolding() {
        #expect(ShowLink.resolve(name: "2026-12-19 show", in: ["2026-12-19 Show"]) == nil)
        #expect(ShowLink.resolve(name: "2026-12-19 Show", in: ["2026-12-19 SHOW", "2026-12-19 Show"]) == "2026-12-19 Show")
    }

    @Test("No prefix, suffix or trimmed match")
    func noLooseMatch() {
        #expect(ShowLink.resolve(name: "2026-12-19 Show", in: ["2026-12-19 Show 2"]) == nil)
        #expect(ShowLink.resolve(name: "2026-12-19 Show 2", in: ["2026-12-19 Show"]) == nil)
        #expect(ShowLink.resolve(name: "Show", in: ["2026-12-19 Show"]) == nil)
        #expect(ShowLink.resolve(name: " Show", in: ["Show"]) == nil)
        #expect(ShowLink.resolve(name: "Show ", in: ["Show"]) == nil)
    }

    @Test("A name not listed gives nil, and so does an empty list")
    func notListed() {
        #expect(ShowLink.resolve(name: "2026-12-19 Gone", in: sharedVectors.map(\.folder)) == nil)
        #expect(ShowLink.resolve(name: "2026-12-19 Show", in: []) == nil)
    }

    @Test("A path-like name only fails to match, and nothing on disk is read")
    func pathLikeName() {
        // resolve takes only [String]: a name that slipped past the parser can't reach the file system.
        #expect(ShowLink.resolve(name: "../../etc", in: ["etc", "2026-12-19 Show"]) == nil)
        #expect(ShowLink.resolve(name: "/", in: ["/"]) == "/")
    }
}
