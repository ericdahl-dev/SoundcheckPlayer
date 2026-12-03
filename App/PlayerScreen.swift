import Meters
import MixerLink
import MixerSwitch
import Playback
import PlayerLayout
import Shows
import ShowTakes
import SwiftUI

/// What the player screen plays (#25): a Take or a folder of Stems, described before it's loaded.
struct PlayerContent {
    /// The screen's title: "Take 2", or the folder's name.
    var title: String
    /// Said above the interface line: the Show a Take is from.
    var subtitle: String?
    var folder: URL
    var stems: [MeterLanes.Stem]
    /// Each USB Channel's Mixer color, as ShowRecorder recorded it; none for a folder of Stems.
    var colors: [Int: MixerColor] = [:]
    var markers: [Player.NamedMarker] = []
    var lengthSeconds: Double = 0
}

extension PlayerContent {
    /// A ShowRecorder Take, with its Sources' names and colors on the meters.
    init(take showTake: ShowTake, show: String) {
        let take = showTake.contents
        // Both channels of a stereo Stem carry its color.
        let colors = take.stems.flatMap { stem in
            let entry = take.metadata.usbChannels.first { $0.usbChannel == stem.usbChannels.first }
            let hue = MixerColor.Hue.allCases.first { $0.name == entry?.color.hue } ?? .off
            return stem.usbChannels.map { ($0, MixerColor(hue: hue, inverted: entry?.color.inverted ?? false)) }
        }
        self.init(title: "Take \(take.metadata.take)", subtitle: show, folder: take.folder,
                  stems: take.stems.map { .init(name: $0.name, usbChannels: $0.usbChannels) },
                  colors: Dictionary(colors, uniquingKeysWith: { first, _ in first }),
                  markers: take.markers.map { .init(position: $0.position, name: $0.name) },
                  lengthSeconds: Double(TakeTransport.open(take).lengthFrames) / Double(max(take.sampleRate, 1)))
    }
}

/// The player screen (#25), like ShowRecorder's record screen: a meter for each channel fills the screen, the name,
/// interface and routing sit on top, and big transport controls sit at the bottom, usable with one hand.
struct PlayerScreen: View {
    let content: PlayerContent
    let player: Player
    let routing: MixerRouting
    /// Play when this isn't loaded yet: the start flow (#32).
    let start: () -> Void

    @State private var idleMeters = MeterModel()
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var flow: StartFlow { routing.flow }
    private var isCurrent: Bool { player.takeFolder == content.folder }
    private var isReading: Bool { flow.step == .reading(content.folder) }
    private var isLandscapePhone: Bool { verticalSizeClass == .compact }
    private var lanes: [MeterLane] { isCurrent ? player.lanes : MeterLanes.lanes(stems: content.stems, outputs: nil) }

    var body: some View {
        Group {
            if isLandscapePhone {
                // Short screen: the meters keep the full height, and the transport is a column at the side.
                HStack(spacing: 0) {
                    VStack(spacing: 4) {
                        PlayerHeader(content: content, player: player, routing: routing, isCurrent: isCurrent, compact: true)
                        meters
                    }
                    VStack(spacing: 8) {
                        MarkerStrip(markers: content.markers, player: player, isCurrent: isCurrent)
                        TransportBar(player: player, isCurrent: isCurrent, isReading: isReading, hasMarkers: !content.markers.isEmpty,
                                     lengthSeconds: content.lengthSeconds, column: true, play: play)
                    }
                    .frame(width: 260)
                    .padding(.trailing, 8)
                }
            } else {
                VStack(spacing: 0) {
                    PlayerHeader(content: content, player: player, routing: routing, isCurrent: isCurrent, compact: false)
                    meters
                    MarkerStrip(markers: content.markers, player: player, isCurrent: isCurrent)
                        .padding(.top, 8)
                    TransportBar(player: player, isCurrent: isCurrent, isReading: isReading, hasMarkers: !content.markers.isEmpty,
                                 lengthSeconds: content.lengthSeconds, column: false, play: play)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }
            }
        }
        .modifier(StartDialog(flow: flow))
        .navigationTitle(content.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear { idleMeters.reset(channelCount: lanes.count) }
    }

    private var meters: some View {
        GeometryReader { geometry in
            // ShowKit's chips when every name fits one at a readable size; else the names go up the lanes, or show for
            // the lane being touched (#53).
            let layout = MeterLaneLayout(channelCount: lanes.count, availableWidth: geometry.size.width)
            let style = LaneNames.style(layout: layout, meterHeight: geometry.size.height - LaneNameMarks.labelHeight,
                                        names: lanes.map(\.name), compact: isLandscapePhone)
            // Off ShowKit's chips, a compact grid draws each lane's number on a Mixer-color bar, as with more than 8
            // lanes; with 8 or fewer it would draw its own chip too, so it gets no names and the marks speak them.
            let showKitNames = style == .underLanes || lanes.count > LaneNames.compactNamedLanes
            MeterGrid(model: isCurrent ? player.meterModel : idleMeters, sources: showKitNames ? sources : [],
                      compact: style == .underLanes ? isLandscapePhone : true)
                .overlay { LaneMarks(lanes: lanes, outputs: isCurrent ? player.snapshot.output?.channelCount : nil) }
                .overlay {
                    if style != .underLanes {
                        LaneNameMarks(lanes: lanes, colors: sources.map(\.color), style: style, speaks: !showKitNames)
                    }
                }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxHeight: .infinity)
    }

    /// Each lane's label: the Stem's name on its Mixer color, or a dash where there's no Stem.
    private var sources: [Source] {
        lanes.map { lane in
            Source(name: lane.name ?? "", color: content.colors[lane.channel] ?? (lane.name == nil ? .off : MixerColor(hue: .white, inverted: false)),
                   hasMixerName: lane.name != nil)
        }
    }

    private func play() {
        if isCurrent { player.togglePause() } else { start() }
    }
}

/// The top of the screen: the Show, the interface and its rate with the status line, and the Mixer's routing with
/// Restore.
private struct PlayerHeader: View {
    let content: PlayerContent
    let player: Player
    let routing: MixerRouting
    let isCurrent: Bool
    let compact: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 2 : 4) {
            if let subtitle = content.subtitle, !compact {
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            HStack(spacing: 6) {
                Image(systemName: "hifispeaker.2").accessibilityHidden(true)
                Text(interfaceLine).lineLimit(compact ? 1 : 2)
            }
            .font(.subheadline)
            if isCurrent, !compact, let status = player.status {
                Text(status).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if isCurrent, !compact, player.snapshot.previewOffered {
                // A prep preview, not the soundcheck (#39): the status line says so while it plays.
                Toggle("Preview: mix all Stems to \(player.snapshot.output?.channelCount == 1 ? "mono" : "stereo")",
                       isOn: Binding(get: { player.snapshot.previewMixing }, set: { player.setPreview($0) }))
                    .font(.subheadline)
            }
            routingRow
            if case .playing(content.folder, let notice?) = routing.flow.step, !compact {
                Text(notice).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.top, compact ? 4 : 8)
    }

    private var interfaceLine: String {
        guard isCurrent, let output = player.snapshot.output else { return "Press Play to open the audio interface." }
        return "\(output.name) · \(PlaybackStatus.rate(output.sampleRate))"
    }

    @ViewBuilder
    private var routingRow: some View {
        HStack(spacing: 8) {
            if let pending = routing.pending {
                Image(systemName: "arrow.triangle.swap").foregroundStyle(.orange).accessibilityHidden(true)
                let summary = pending.change.summary
                let plural = summary.hasPrefix("Channels") || summary.contains(" and ")
                Text("\(summary) \(plural ? "are" : "is") on USB.").font(.subheadline)
                Spacer(minLength: 8)
                if !player.isPlaying {
                    Button {
                        Task { await routing.restore() }
                    } label: {
                        if routing.isRestoring { ProgressView() } else { Text("Restore").font(.callout.weight(.semibold)) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.primary)
                    .foregroundStyle(.background)
                    .frame(minHeight: 44)
                    .disabled(routing.isRestoring)
                }
            } else {
                Image(systemName: "slider.vertical.3").accessibilityHidden(true)
                Text(routing.address.isEmpty ? "No mixer set up: set its USB returns by hand." : "Mixer inputs not switched.")
                    .font(.subheadline)
            }
        }
        .foregroundStyle(.primary)
        if let problem = routing.restoreProblem, routing.pending != nil {
            Text(problem).font(.footnote).foregroundStyle(.orange)
        }
    }
}

/// What the player draws over ShowKit's meter grid (#25): a veil over channels with no Stem, a mark on Stems the
/// interface has no output for, and a bracket joining a stereo pair. Laid out with the grid's own `MeterLaneLayout`,
/// so each sits on its lane.
private struct LaneMarks: View {
    let lanes: [MeterLane]
    let outputs: Int?

    var body: some View {
        GeometryReader { geometry in
            let layout = MeterLaneLayout(channelCount: lanes.count, availableWidth: geometry.size.width)
            let width = layout.laneWidth
            let step = width + layout.spacing
            let total = Double(lanes.count) * width + Double(max(lanes.count - 1, 0)) * layout.spacing
            let start = (geometry.size.width - total) / 2
            ForEach(lanes, id: \.channel) { lane in
                let x = start + Double(lane.channel - 1) * step
                if lane.kind != .playing {
                    Rectangle()
                        .fill(Color.screenBackground.opacity(0.6))
                        .frame(width: width, height: geometry.size.height)
                        .position(x: x + width / 2, y: geometry.size.height / 2)
                }
                if lane.kind == .unplayable {
                    Image(systemName: "speaker.slash.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .frame(width: width)
                        .position(x: x + width / 2, y: 10)
                }
                if lane.pair == .left {
                    // From the middle of the left lane to the middle of the right one, with a tick down at each end.
                    Path { path in
                        path.move(to: CGPoint(x: x + width / 2, y: 6))
                        path.addLine(to: CGPoint(x: x + width / 2, y: 1))
                        path.addLine(to: CGPoint(x: x + step + width / 2, y: 1))
                        path.addLine(to: CGPoint(x: x + step + width / 2, y: 6))
                    }
                    .stroke(.primary, lineWidth: 2)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHidden(spoken.isEmpty)
    }

    /// The lanes' marks in words, for VoiceOver.
    private var spoken: String {
        var parts: [String] = []
        let empty = lanes.filter { $0.kind == .empty }.map(\.channel)
        if !empty.isEmpty { parts.append("No Stem on channel\(empty.count == 1 ? "" : "s") \(PlaybackStatus.ranges(empty)).") }
        let unplayable = lanes.filter { $0.kind == .unplayable }.map(\.channel)
        if !unplayable.isEmpty, let outputs {
            parts.append("Channel\(unplayable.count == 1 ? "" : "s") \(PlaybackStatus.ranges(unplayable)) won't play: the interface has \(outputs) output\(outputs == 1 ? "" : "s").")
        }
        for lane in lanes where lane.pair == .left {
            parts.append("\(lane.name ?? "A Stem") is a stereo pair on channels \(lane.channel) and \(lane.channel + 1).")
        }
        return parts.joined(separator: " ")
    }
}

/// Stem names written up the lanes, or the touched lane's name, when ShowKit's chips would cut them short (#53).
/// Placed with the grid's own `MeterLaneLayout`, like `LaneMarks`.
private struct LaneNameMarks: View {
    let lanes: [MeterLane]
    let colors: [MixerColor]
    let style: LaneNameStyle
    /// Whether VoiceOver hears the names here: when the grid was given none.
    let speaks: Bool

    /// The lane's number and color bar under the meter, which the names stay above.
    static let labelHeight = 26.0

    @State private var touched: Int?

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let layout = MeterLaneLayout(channelCount: lanes.count, availableWidth: width)
            let meterBottom = geometry.size.height - Self.labelHeight
            switch style {
            case .alongLanes(let size):
                // The rule keeps chips in the meter's foot when it can; at the floor size (a short Mac window) a longer
                // name takes more of the meter rather than being cut short.
                let longest = meterBottom - 4
                ForEach(lanes.filter { $0.name != nil }, id: \.channel) { lane in
                    let name = lane.name ?? ""
                    let length = min(LaneNames.chipLength(of: name, pointSize: size), longest)
                    let x = LaneNames.laneStart(lane.channel - 1, layout: layout, width: width) + layout.laneWidth / 2
                    chip(name, color: color(lane), size: size)
                        .frame(width: length, height: layout.laneWidth - 2)
                        .rotationEffect(.degrees(-90))
                        .position(x: x, y: meterBottom - 2 - length / 2)
                        .opacity(lane.kind == .playing ? 1 : 0.5)
                }
                .allowsHitTesting(false)
            case .onTouch:
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { touched = LaneNames.lane(atX: $0.location.x, layout: layout, width: width) }
                        .onEnded { _ in touched = nil })
                if let touched, lanes.indices.contains(touched), let name = lanes[touched].name {
                    let x = LaneNames.laneStart(touched, layout: layout, width: width) + layout.laneWidth / 2
                    chip(name, color: color(lanes[touched]), size: LaneNames.fullSize + 4)
                        .fixedSize()
                        .padding(.vertical, 4)
                        .position(x: min(max(x, 60), width - 60), y: 24)
                        .allowsHitTesting(false)
                }
            case .underLanes:
                EmptyView()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHidden(!speaks)
    }

    private func color(_ lane: MeterLane) -> MixerColor {
        colors.indices.contains(lane.channel - 1) ? colors[lane.channel - 1] : MixerColor(hue: .white, inverted: false)
    }

    /// The name on its Mixer color, drawn as ShowKit draws a chip.
    private func chip(_ name: String, color: MixerColor, size: Double) -> some View {
        Text(name)
            .font(.system(size: size, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 4)
            .foregroundStyle(color.inverted ? Color.black : color.chipColor)
            .background(color.inverted ? color.chipColor : Color.screenBackground.opacity(0.85), in: RoundedRectangle(cornerRadius: 3))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(color.chipColor.opacity(0.6)))
    }

    private var spoken: String {
        lanes.compactMap { lane in lane.name.map { "Channel \(lane.channel), \($0)." } }.joined(separator: " ")
    }
}

extension MixerColor {
    /// ShowKit's chip colors (its `swiftUIColor` isn't public).
    fileprivate var chipColor: Color {
        switch hue {
        case .off: .secondary
        case .red: .red
        case .green: .green
        case .yellow: .yellow
        case .blue: .blue
        case .magenta: .pink
        case .cyan: .cyan
        case .white: .primary
        }
    }
}

/// The Markers' names above the bar, each a jump; the one playing is filled.
private struct MarkerStrip: View {
    let markers: [Player.NamedMarker]
    let player: Player
    let isCurrent: Bool

    var body: some View {
        if !markers.isEmpty {
            let rate = isCurrent ? player.sampleRate : 48_000
            let position = isCurrent ? player.snapshot.position : 0
            let here = markers.lastIndex { $0.position <= position }
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(markers.enumerated()), id: \.offset) { index, marker in
                            Button {
                                player.jump(toFrame: marker.position)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "flag.fill").foregroundStyle(index == here ? Color.black : .orange)
                                    Text(marker.name.isEmpty ? "Marker" : marker.name).font(.callout.weight(.semibold))
                                    Text(clock(Double(marker.position) / rate)).font(.callout).monospacedDigit()
                                }
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .foregroundStyle(index == here ? Color.black : .primary)
                                .background(index == here ? Color.orange : Color.secondary.opacity(0.18), in: Capsule())
                                .contentShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(!isCurrent)
                            .accessibilityLabel("Jump to \(marker.name.isEmpty ? "Marker" : marker.name), \(clock(Double(marker.position) / rate))")
                            .id(index)
                        }
                    }
                }
                // A side gutter inside the scroll (#53): the first and last chips scroll fully into view, clear of the
                // edge, and the playing one lines up at the gutter. Centered, it cut the first chip off in the
                // landscape column.
                .contentMargins(.horizontal, 16, for: .scrollContent)
                .onChange(of: here) { _, index in
                    if let index { withAnimation { reader.scrollTo(index, anchor: .leading) } }
                }
            }
        }
    }
}

/// Big Play/Pause, the jumps, and the position and length (#25). Every target is at least 60 pt and the labels are in
/// the primary color at callout size or larger, for a dark room (#37). At accessibility text sizes the bar wraps.
private struct TransportBar: View {
    let player: Player
    let isCurrent: Bool
    let isReading: Bool
    let hasMarkers: Bool
    let lengthSeconds: Double
    /// The landscape column: the jumps under Play.
    let column: Bool
    let play: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: column ? 8 : 10) {
            clockRow
            if column || typeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    playButton
                    HStack(spacing: 12) { toStart; previous; next }
                }
            } else {
                // Play in the middle with a Marker jump on each side, and the start at the leading edge.
                HStack(spacing: 0) {
                    toStart
                    Spacer(minLength: 4)
                    HStack(spacing: 16) { previous; playButton; next }
                    Spacer(minLength: 4)
                    toStart.hidden().accessibilityHidden(true)
                }
                .frame(maxWidth: 560)
            }
        }
        .foregroundStyle(.primary)
    }

    private var clockRow: some View {
        let seconds = isCurrent ? player.seconds : 0
        let length = isCurrent && player.lengthSeconds > 0 ? player.lengthSeconds : lengthSeconds
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                Text(clock(seconds)).font(.title2.weight(.semibold)).monospacedDigit()
                Text("of \(clock(length))").font(.callout).monospacedDigit().foregroundStyle(.secondary)
            }
            VStack(spacing: 2) {
                Text(clock(seconds)).font(.title2.weight(.semibold)).monospacedDigit()
                Text("of \(clock(length))").font(.callout).monospacedDigit().foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Position \(clock(seconds)) of \(clock(length))")
    }

    private var playButton: some View {
        Button(action: play) {
            ZStack {
                Circle().fill(.primary)
                if isReading {
                    ProgressView().tint(Color.screenBackground)
                } else {
                    Image(systemName: isCurrent && player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color.screenBackground)
                }
            }
            .frame(width: 84, height: 84)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(isReading)
        .accessibilityLabel(isCurrent && player.isPlaying ? "Pause" : "Play")
    }

    private var toStart: some View {
        jumpButton("backward.end.fill", "Start", label: "Jump to the start", enabled: isCurrent) { player.jumpToStart() }
    }

    private var previous: some View {
        jumpButton("chevron.backward.2", "Marker", label: "Previous Marker", enabled: isCurrent && hasMarkers) { player.previousMarker() }
    }

    private var next: some View {
        jumpButton("chevron.forward.2", "Marker", label: "Next Marker", enabled: isCurrent && hasMarkers) { player.nextMarker() }
    }

    private func jumpButton(_ symbol: String, _ title: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: symbol).font(.title2.weight(.semibold))
                Text(title).font(.callout)
            }
            .frame(minWidth: 64, minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .accessibilityLabel(label)
    }
}

/// Whole seconds as "1:02".
private func clock(_ seconds: Double) -> String {
    let whole = Int(max(seconds, 0))
    return String(format: "%d:%02d", whole / 60, whole % 60)
}

extension Color {
    /// The screen behind everything, for a veil or for text on a filled button.
    static var screenBackground: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }
}
