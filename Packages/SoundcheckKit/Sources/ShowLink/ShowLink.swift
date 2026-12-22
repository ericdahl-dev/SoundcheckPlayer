import Foundation

/// What a link that opened SoundcheckPlayer asks for.
public enum ShowLinkRequest: Equatable, Sendable {
    /// A Show, by its folder name: decoded once, checked, and in NFC. Match it with `ShowLink.resolve`, never as a path.
    case show(name: String)
    /// Our scheme with no host, or a host other than `show`: bring the app to the front and do nothing else.
    case foreground
    /// Not a link we can read, including another app's scheme. The link's text is never shown.
    case malformed
}

/// ShowRecorder's Show link, `soundcheckplayer://show?name=<folder name, percent-encoded>`.
///
/// The name is the Show's folder name, the same `ShowSummary.name` both apps list. Anyone can send this scheme, so the
/// link is untrusted: it is read here, strictly, by hand rather than through `URLComponents`, whose handling of bad
/// escapes differs between Foundation versions and platforms. Then it is only ever compared with names already listed.
public enum ShowLink {
    public static let scheme = "soundcheckplayer"
    public static let host = "show"
    /// The longest link read, in UTF-8 bytes. A link from a `URL` is ASCII, so these are its characters.
    public static let maxLinkLength = 2048
    /// The longest folder name on APFS and HFS+, in UTF-8 bytes.
    public static let maxNameBytes = 255

    public static func parse(_ url: URL) -> ShowLinkRequest { parse(url.absoluteString) }

    public static func parse(_ link: String) -> ShowLinkRequest {
        guard link.utf8.count <= maxLinkLength else { return .malformed }
        // Delimiters are found by Unicode scalar, not by Character, so a combining mark after a "&" or "=" can't hide it.
        let all = Substring(link).unicodeScalars

        // The scheme, up to the first ":".
        guard let colon = all.firstIndex(of: ":") else { return .malformed }
        guard asciiLowercased(all[..<colon]) == scheme else { return .malformed }
        var rest = all[all.index(after: colon)...]

        // A fragment is never part of the link we read.
        if let hash = rest.firstIndex(of: "#") { rest = rest[..<hash] }

        // The host: after "//", up to the path or the query. No "//" means no host.
        guard rest.starts(with: "//".unicodeScalars) else { return .foreground }
        rest = rest.dropFirst(2)
        let hostEnd = rest.firstIndex { $0 == "/" || $0 == "?" } ?? rest.endIndex
        guard asciiLowercased(rest[..<hostEnd]) == host else { return .foreground }
        rest = rest[hostEnd...]

        // The path: empty or "/".
        let pathEnd = rest.firstIndex(of: "?") ?? rest.endIndex
        let path = rest[..<pathEnd]
        guard path.isEmpty || path.elementsEqual("/".unicodeScalars) else { return .malformed }
        let query = pathEnd == rest.endIndex ? rest[pathEnd...] : rest[rest.index(after: pathEnd)...]

        // Exactly one `name` with a value. Every item is decoded, so a bad escape anywhere is malformed; items other
        // than `name` are then ignored, so a later `id=` needs no new build here.
        var names: [String?] = []
        for item in query.split(separator: "&", omittingEmptySubsequences: true) {
            let equals = item.firstIndex(of: "=")
            guard let key = decode(item[..<(equals ?? item.endIndex)]) else { return .malformed }
            var value: String?
            if let equals {
                guard let decoded = decode(item[item.index(after: equals)...]) else { return .malformed }
                value = decoded
            }
            if key == "name" { names.append(value) }
        }
        guard names.count == 1, let name = names[0], isFolderName(name) else { return .malformed }
        return .show(name: name.precomposedStringWithCanonicalMapping)
    }

    /// The listed Show the name is, or nil. Only exact equality in NFC, with no case folding, trimming or prefix match,
    /// and never a path: it takes only names already listed from disk and gives back the listed one, as it was listed.
    /// When a name is listed in two forms, the one with the link's exact bytes wins.
    public static func resolve(name: String, in names: [String]) -> String? {
        let bytes = Array(name.utf8)
        if let exact = names.first(where: { $0.utf8.elementsEqual(bytes) }) { return exact }
        let nfc = Array(name.precomposedStringWithCanonicalMapping.utf8)
        return names.first { $0.precomposedStringWithCanonicalMapping.utf8.elementsEqual(nfc) }
    }

    /// Whether a decoded name can be a Show's folder: not empty, at most 255 UTF-8 bytes, no "/", no control
    /// character (Unicode category Cc, NUL and U+007F included), no bidirectional control or line or paragraph
    /// separator (`isRefused`), and no leading dot, which covers "." and "..". Everything else is allowed, since a user
    /// can rename a folder outside ShowRecorder. Checked by Unicode scalar, not by Character, so a combining mark after
    /// the dot can't hide it.
    static func isFolderName(_ name: String) -> Bool {
        !name.isEmpty
            && name.utf8.count <= maxNameBytes
            && name.unicodeScalars.first != "."
            && !name.unicodeScalars.contains { $0 == "/" || $0.properties.generalCategory == .control || isRefused($0) }
    }

    /// Characters that can make a name read differently from what it is: U+2028 and U+2029 (line and paragraph
    /// separators, categories Zl and Zp), U+202A to U+202E (bidirectional embeddings and overrides) and U+2066 to
    /// U+2069 (bidirectional isolates). No Show folder ShowRecorder writes has them.
    static func isRefused(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x2028...0x202E, 0x2066...0x2069: true
        default: false
        }
    }

    /// Percent-decodes once. Nil for a "%" not followed by two hex digits, or bytes that aren't UTF-8. A "+" stays "+".
    static func decode(_ text: Substring.UnicodeScalarView) -> String? {
        var bytes: [UInt8] = []
        var utf8 = Substring(text).utf8.makeIterator()
        while let byte = utf8.next() {
            guard byte == UInt8(ascii: "%") else { bytes.append(byte); continue }
            guard let high = utf8.next().flatMap(hexValue), let low = utf8.next().flatMap(hexValue) else { return nil }
            bytes.append(high << 4 | low)
        }
        return String(validating: bytes, as: UTF8.self)
    }

    private static func hexValue(_ byte: UInt8) -> UInt8? {
        switch byte {
        case UInt8(ascii: "0")...UInt8(ascii: "9"): byte - UInt8(ascii: "0")
        case UInt8(ascii: "a")...UInt8(ascii: "f"): byte - UInt8(ascii: "a") + 10
        case UInt8(ascii: "A")...UInt8(ascii: "F"): byte - UInt8(ascii: "A") + 10
        default: nil
        }
    }

    /// ASCII-only lowercasing, so no locale or Unicode case rule can make another scheme or host match.
    private static func asciiLowercased(_ text: Substring.UnicodeScalarView) -> String {
        String(decoding: Substring(text).utf8.map { (0x41...0x5A).contains($0) ? $0 | 0x20 : $0 }, as: UTF8.self)
    }
}
