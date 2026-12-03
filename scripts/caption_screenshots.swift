#!/usr/bin/env swift
// Draws each App Store frame's caption in a headline band above it (docs/app-store/screenshots/README.md).
//
//   swift scripts/caption_screenshots.swift            writes captioned/{iphone-6.9,ipad-13}/ from the raw frames
//   swift scripts/caption_screenshots.swift --test     checks the layout, and that the manifest and listing.md match captions.json
//
// Captions come from docs/app-store/screenshots/captions.json only. The raw frames are left as they are.
import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let shots = root.appending(path: "docs/app-store/screenshots")

struct Layout {
    var band: CGRect
    var frame: CGRect

    /// Where the band and the scaled-down frame go on a canvas the frame's own size, measured from the top left.
    /// The band takes the top 13%; the frame, scaled with its shape kept, fills the rest above a small margin.
    static func of(canvas: CGSize) -> Layout {
        let band = CGRect(x: 0, y: 0, width: canvas.width, height: (canvas.height * 0.13).rounded())
        let height = canvas.height - band.height - (canvas.height * 0.025).rounded()
        let width = (height * canvas.width / canvas.height).rounded()
        return Layout(band: band, frame: CGRect(x: ((canvas.width - width) / 2).rounded(), y: band.maxY, width: width, height: height))
    }
}

func loadCaptions() throws -> [String: String] {
    try JSONDecoder().decode([String: String].self, from: Data(contentsOf: shots.appending(path: "captions.json")))
}

/// The captions in the manifest's table, by file name without ".png".
func manifestCaptions() throws -> [String: String] {
    try tableCaptions(in: shots.appending(path: "README.md"))
}

/// The captions in listing.md's screenshot plan, by file name without ".png" or its folder.
func listingCaptions() throws -> [String: String] {
    try tableCaptions(in: shots.deletingLastPathComponent().appending(path: "listing.md"))
}

/// A Markdown table's rows of the form `| 1 | `…/01-name.png` | Caption |`, by file name.
func tableCaptions(in file: URL) throws -> [String: String] {
    let text = try String(contentsOf: file, encoding: .utf8)
    var captions: [String: String] = [:]
    let row = try Regex<(Substring, Substring, Substring)>(#"^\| \d+ \| `(?:[^`]*/)?([^`/]+)\.png` \| ([^|]+) \|"#)
    for line in text.split(separator: "\n") {
        guard let match = line.firstMatch(of: row) else { continue }
        captions[String(match.1)] = match.2.trimmingCharacters(in: .whitespaces)
    }
    return captions
}

// MARK: - Drawing

/// The frame, scaled into its place under a band holding the caption in the system font (SF, as the app uses), on
/// the app's dark background. Same pixel size as the frame, no alpha.
func captioned(_ image: CGImage, caption: String) -> CGImage {
    let canvas = CGSize(width: image.width, height: image.height)
    let layout = Layout.of(canvas: canvas)
    let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(origin: .zero, size: canvas))
    // CoreGraphics measures from the bottom left.
    func flipped(_ rect: CGRect) -> CGRect { CGRect(x: rect.minX, y: canvas.height - rect.maxY, width: rect.width, height: rect.height) }

    let frame = flipped(layout.frame)
    // A phone's screen has round corners; an iPad's are tighter, and must not cut into its status bar's "9:41".
    let radius = frame.width * (canvas.width / canvas.height < 0.6 ? 0.06 : 0.025)
    let corners = CGPath(roundedRect: frame, cornerWidth: radius, cornerHeight: radius, transform: nil)
    context.saveGState()
    context.addPath(corners)
    context.clip()
    context.interpolationQuality = .high
    context.draw(image, in: frame)
    context.restoreGState()
    context.addPath(corners)
    context.setStrokeColor(CGColor(gray: 0.22, alpha: 1))
    context.setLineWidth((canvas.width * 0.0025).rounded())
    context.strokePath()

    let font = NSFont.systemFont(ofSize: (canvas.height * 0.033).rounded(), weight: .bold)
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineHeightMultiple = 0.95
    let text = NSAttributedString(string: caption, attributes: [
        .font: font, .foregroundColor: NSColor.white, .paragraphStyle: paragraph, .kern: -font.pointSize * 0.01])
    let setter = CTFramesetterCreateWithAttributedString(text)
    func size(_ width: CGFloat) -> CGSize {
        CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(), nil, CGSize(width: width, height: .greatestFiniteMagnitude), nil)
    }
    // Balanced lines: the narrowest width that needs no more lines than the widest, so a wrapped caption doesn't
    // leave one word alone on its last line.
    var width = min(canvas.width * 0.86, font.pointSize * 13)
    let lines = size(width).height
    while width > canvas.width * 0.4, size(width - 8).height <= lines { width -= 8 }
    width += 4
    let fit = size(width)
    let band = flipped(layout.band)
    let box = CGRect(x: (canvas.width - width) / 2, y: band.midY - fit.height / 2 - band.height * 0.02, width: width, height: ceil(fit.height))
    CTFrameDraw(CTFramesetterCreateFrame(setter, CFRange(), CGPath(rect: box, transform: nil), nil), context)
    return context.makeImage()!
}

func run() throws {
    let captions = try loadCaptions()
    for folder in ["iphone-6.9", "ipad-13"] {
        let source = shots.appending(path: folder)
        let target = shots.appending(path: "captioned/\(folder)")
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        for file in try FileManager.default.contentsOfDirectory(atPath: source.path).filter({ $0.hasSuffix(".png") }).sorted() {
            guard let caption = captions[String(file.dropLast(4))] else { print("No caption for \(folder)/\(file)"); exit(1) }
            let input = CGImageSourceCreateWithURL(source.appending(path: file) as CFURL, nil)!
            let image = captioned(CGImageSourceCreateImageAtIndex(input, 0, nil)!, caption: caption)
            let output = CGImageDestinationCreateWithURL(target.appending(path: file) as CFURL, UTType.png.identifier as CFString, 1, nil)!
            CGImageDestinationAddImage(output, image, nil)
            guard CGImageDestinationFinalize(output) else { print("Couldn't write \(folder)/\(file)"); exit(1) }
            print("captioned/\(folder)/\(file)")
        }
    }
}

// MARK: - Checks

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if !ok { failures += 1; print("FAIL: \(what)") }
}

func runTests() throws {
    for canvas in [CGSize(width: 1320, height: 2868), CGSize(width: 2064, height: 2752)] {
        let layout = Layout.of(canvas: canvas)
        let name = "\(Int(canvas.width))x\(Int(canvas.height))"
        let aspect = canvas.width / canvas.height
        check(abs(layout.frame.width / layout.frame.height - aspect) < 0.002, "\(name): the frame keeps its shape")
        check(layout.frame.width < canvas.width && layout.frame.width > canvas.width * 0.7, "\(name): the frame is scaled down, not by much")
        check(abs(layout.frame.midX - canvas.width / 2) < 1, "\(name): the frame is centered")
        check(layout.band.height > canvas.height * 0.08, "\(name): the band has room for the headline")
        check(layout.band.maxY <= layout.frame.minY, "\(name): the band is above the frame")
        check(layout.frame.maxY <= canvas.height, "\(name): the frame fits on the canvas")
    }
    let captions = try loadCaptions()
    check(captions["01-playing-into-mixer-dark"] == "Play your show back into the mixer", "captions.json has caption 1")
    check(try manifestCaptions() == captions, "the manifest's table matches captions.json")
    check(try listingCaptions() == captions, "listing.md's screenshot plan matches captions.json")
    for folder in ["iphone-6.9", "ipad-13"] {
        let names = try FileManager.default.contentsOfDirectory(atPath: shots.appending(path: folder).path)
            .filter { $0.hasSuffix(".png") }.map { String($0.dropLast(4)) }
        check(!names.isEmpty && names.allSatisfy { captions[$0] != nil }, "\(folder): every frame has a caption")
    }
    print(failures == 0 ? "All checks passed." : "\(failures) checks failed.")
    exit(failures == 0 ? 0 : 1)
}

if CommandLine.arguments.contains("--test") { try runTests() } else { try run() }
