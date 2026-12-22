import Appearance
import Meters
import MixerLink
import MixerSwitch
import Playback
import PlayerLayout
import Shows
import ShowTakes
import StemFolder
import SwiftUI

/// What the player screen plays (#25): a Take or a folder of Stems, described before it's loaded.
struct PlayerContent {
    /// The screen's title: "Take 2", or the folder's name.
    var title: String
    /// The Show a Take is from, or a folder's Stem count.
    var subtitle: String?
    var folder: URL
    var stems: [MeterLanes.Stem]
    /// Each USB Channel's Mixer color, as ShowRecorder recorded it; none for a folder of Stems.
    var colors: [Int: MixerColor] = [:]
    var markers: [Player.NamedMarker] = []
    var lengthSeconds: Double = 0
    /// A Folder of Stems, not a ShowRecorder Take.
    var isFolder = false

    /// The context row (#67): "Saturday Show · Take 2", or "Scarlett · 13 Stems".
    var contextLine: String {
        guard let subtitle else { return title }
        return isFolder ? "\(title) · \(subtitle)" : "\(subtitle) · \(title)"
    }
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

/// The player screen (#25, #67), a sibling of ShowRecorder's record screen: a one-row header with status chips, the
/// meters filling the screen, then the Markers, the clock and the transport, with Play in Record's place. On a
/// landscape iPhone, ShowRecorder's landscape: a 44 pt top row, the meters at full height and a transport column.
struct PlayerScreen: View {
    let content: PlayerContent
    let player: Player
    let routing: MixerRouting
    /// Play when this isn't loaded yet: the start flow (#32).
    let start: () -> Void
    /// A Folder of Stems' channel mapping; nil for a Take.
    var editChannels: (() -> Void)?

    @State private var idleMeters = MeterModel()
    @State private var sheet: PlayerSheet?
    /// Where a drag on the progress line would land, while the finger is down (#75): the clock and the head follow it.
    @State private var scrubFrame: Int?
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.appearanceMode) private var mode
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPushed
    @Environment(ShowLinkCenter.self) private var linkCenter: ShowLinkCenter?

    /// A Show link's banner is showing over the rows above the transport (`linkBanner`).
    private var linkBannerShown: Bool { linkCenter?.line != nil }

    private var flow: StartFlow { routing.flow }
    private var isCurrent: Bool { player.takeFolder == content.folder }
    private var isReading: Bool { flow.step == .reading(content.folder) }
    private var isLandscapePhone: Bool { verticalSizeClass == .compact }
    private var lanes: [MeterLane] { isCurrent ? player.lanes : MeterLanes.lanes(stems: content.stems, outputs: nil) }
    private var tones: Tones { Tones(mode: mode) }

    /// The Mixer chip: the Mixer's address. A Debug screenshot of a mixer simulator on 127.0.0.1 can show a LAN address
    /// with `-previewMixerLabel` (docs/app-store/screenshots).
    private var mixerLabel: String? {
        #if DEBUG
        PreviewMixerLabel.label(address: routing.address, asked: UserDefaults.standard.string(forKey: "previewMixerLabel"))
        #else
        routing.address.isEmpty ? nil : routing.address
        #endif
    }

    private var state: PlayerState {
        let snapshot = player.snapshot
        let current = isCurrent
        return PlayerState(
            isLoaded: current, isPlaying: current && player.isPlaying, interface: current ? snapshot.output?.name : nil,
            outputs: current ? snapshot.output?.channelCount : nil, sampleRate: current ? snapshot.output?.sampleRate : nil,
            previewOffered: current && snapshot.previewOffered, previewMixing: current && snapshot.previewMixing,
            mixer: mixerLabel,
            switched: routing.pending.flatMap { pending in
                // In USB Channels, as the lanes are numbered, and only those the Mixer read back on USB (#124).
                let usb = pending.confirmedUSBChannels
                return usb.isEmpty ? nil : PlaybackStatus.ranges(usb).replacingOccurrences(of: "–", with: "-")
            },
            unplayableChannels: current ? lanes.filter { $0.kind == .unplayable }.count : 0,
            stemCount: content.stems.count,
            switchUnconfirmed: routing.pending?.hasUnconfirmedUSB ?? false,
            notice: flow.switchNotice(for: content.folder, outputs: current ? snapshot.output?.channelCount : nil))
    }

    var body: some View {
        Group {
            if isLandscapePhone {
                landscape
            } else {
                portrait
            }
        }
        .modifier(StartDialog(flow: flow))
        .navigationTitle(content.title)
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #else
        .navigationBarBackButtonHidden()
        // The output can be checked and changed from the player too, not only from the list (UX-28).
        .toolbar { OutputMenu(outputs: player.outputs) }
        #endif
        // A Folder of Stems' channels load after the screen appears: the idle grid is sized again when they do, so its
        // lanes and channel numbers show before Play (UX-12).
        .onChange(of: lanes.count) { _, count in idleMeters.reset(channelCount: count) }
        .onAppear {
            idleMeters.reset(channelCount: lanes.count)
            #if DEBUG
            // `-previewSheet mixer` (Debug only): opens a sheet, for screenshots.
            sheet = UserDefaults.standard.string(forKey: "previewSheet").flatMap(PlayerSheet.init(rawValue:))
            #endif
        }
        .sheet(item: $sheet) { sheet in
            Group {
                switch sheet {
                case .settings: SettingsSheet(routing: routing)
                case .mixer:
                    MixerSheetView(routing: routing, sheet: mixerSheet, channels: { self.sheet = .channels })
                case .channels:
                    ChannelsSheet(content: content, lanes: lanes, status: isCurrent ? player.status : nil,
                                  edit: editChannels.map { edit in { self.sheet = nil; edit() } })
                case .markers: MarkersSheet(markers: content.markers, player: player, isCurrent: isCurrent)
                }
            }
            .showLinkMessageInSheet()
        }
        .countsAsOpen(sheet != nil)
        // While this screen shows, a Show link offers its Show in the banner and never moves the screen (decision 1).
        .countsAsOpenWhileShown()
    }

    // MARK: - Layouts

    private var portrait: some View {
        VStack(spacing: 12) {
            VStack(spacing: 8) {
                header
                PlayerStatusStrip(chips: PlayerChips.chips(for: state), tap: tap)
                switchNotice
                RestoreBanner(routing: routing, player: player)
            }
            .padding(.horizontal, 16)
            meters
            VStack(spacing: 10) {
                // The Markers, the progress line, the clock and the Take line: the room the link's banner may cover.
                VStack(spacing: 10) {
                    if !content.markers.isEmpty {
                        if linkBannerShown {
                            // Its place, empty while the banner shows (`linkBanner`).
                            Color.clear.frame(height: 44).accessibilityHidden(true)
                        } else {
                            MarkerStrip(markers: content.markers, player: player, isCurrent: isCurrent, scrubFrame: scrubFrame)
                        }
                    }
                    MarkerProgress(content: content, player: player, isCurrent: isCurrent, scrubFrame: $scrubFrame, overhang: 10,
                                   covered: linkBannerShown)
                        .padding(.horizontal, 16)
                        .coveredByLinkBanner(linkBannerShown)
                    clockRow(size: 44).coveredByLinkBanner(linkBannerShown)
                    contextRow.padding(.horizontal, 16).coveredByLinkBanner(linkBannerShown)
                }
                .overlay(alignment: .bottom) { linkBanner.frame(maxWidth: 560).padding(.horizontal, 16) }
                // While the banner shows, over the transport's circles, which draw outside the row's frame. Otherwise in
                // its usual place, so the transport takes its taps as before.
                .zIndex(linkBannerShown ? 1 : 0)
                TransportRow(player: player, isCurrent: isCurrent, isReading: isReading,
                             jumps: TransportRules.markerJumps(markerCount: content.markers.count, isLoaded: isCurrent), play: play)
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 16)
            }
            .padding(.bottom, 8)
        }
        .padding(.top, 4)
    }

    private var landscape: some View {
        VStack(spacing: 4) {
            HStack(spacing: 10) {
                header.frame(maxWidth: 260, alignment: .leading)
                PlayerStatusStrip(chips: PlayerChips.chips(for: state), tap: tap)
                settingsButton
            }
            .frame(height: 44)
            .padding(.horizontal, 8)
            HStack(alignment: .top, spacing: 8) {
                VStack(spacing: 4) {
                    switchNotice
                    RestoreBanner(routing: routing, player: player)
                    meters
                }
                VStack(alignment: .leading, spacing: 8) {
                    // The title and clock, the progress line and the Markers: the room the link's banner may cover.
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(content.title).font(.headline).lineLimit(1)
                            clockText(size: 22)
                        }
                        .coveredByLinkBanner(linkBannerShown)
                        MarkerProgress(content: content, player: player, isCurrent: isCurrent, scrubFrame: $scrubFrame, overhang: 8,
                                       covered: linkBannerShown)
                            .coveredByLinkBanner(linkBannerShown)
                        // While the banner shows, the Markers' place is empty (`linkBanner`); it is flexible either way.
                        if !content.markers.isEmpty, !linkBannerShown {
                            MarkerStrip(markers: content.markers, player: player, isCurrent: isCurrent, scrubFrame: scrubFrame, vertical: true)
                        } else {
                            Spacer(minLength: 0)
                        }
                    }
                    // Fills the column, so no row content peeks out at the banner's corner.
                    .overlay(alignment: .bottom) { linkBanner.frame(maxWidth: .infinity) }
                    // While the banner shows, over the transport's circles, which draw outside the column's frame.
                    .zIndex(linkBannerShown ? 1 : 0)
                    TransportColumn(player: player, isCurrent: isCurrent, isReading: isReading,
                                    jumps: TransportRules.markerJumps(markerCount: content.markers.count, isLoaded: isCurrent), play: play)
                }
                .frame(width: 216)
                .padding(.bottom, 4)
            }
            .padding(.horizontal, 8)
        }
    }

    /// The Show link's message, on the player: pinned just above the transport controls, drawn over what is there and
    /// taking no layout height, so the meters keep theirs (Eric, 2026-12-20, option A). It covers the Markers, the
    /// progress line, the clock and the Take line while it shows. VoiceOver reads it before the transport.
    ///
    /// It is an overlay on the stack of those rows, which ends just above the transport (in landscape, the part of the
    /// 216 pt column above it). An overlay never changes the size of what it is on, and that stack's height comes from
    /// its rows alone, so the banner can't take height from the meters. The overlay offers the banner that stack's size;
    /// the banner takes its natural height when it fits and otherwise fits the offer, its action laid out first and its
    /// text taking what is left: whole when it fits, cut only as the last resort (`ShowLinkMessageView.messageText`),
    /// so it never grows past that stack and Close and the action stay on screen without scrolling. The 8 pt under it
    /// is padding, inside what the overlay offers, not an offset. No measured heights: an earlier version measured
    /// the stack and scrolled the banner, and at the largest text sizes the action ended three scroll pages down, out
    /// of reach (Simulator, #206).
    ///
    /// The rows it covers are invisible, keeping their size, and hidden from VoiceOver, while it shows (Eric, 2026-12-21).
    ///
    /// While it shows, the Markers' strip is taken out and its place left empty, the same size. The strip is a scroll
    /// view, and in the Simulator (#206, 3bd859e) the parts of the banner drawn over it took no taps: "Show its Takes" on
    /// a landscape iPhone at the largest size, and Close in portrait. With nothing under the banner but plain rows, every
    /// part of it takes taps. The strip scrolls back to the current Marker when it returns.
    ///
    /// No player is passed, so a "not found" note here has no ShowRecorder button (Eric, 2026-12-20, choice A): with it
    /// and its notes the banner could not fit the room above the transport. The list, a Show's Take list and the
    /// welcome screen keep it.
    private var linkBanner: some View {
        ShowLinkMessageView(maxLines: 3)
            // Clear of the transport circles, which draw outside TransportRow's frame.
            .padding(.bottom, 8)
            .accessibilitySortPriority(1)
    }

    // MARK: - Pieces

    /// Back, the dot and word with the interface line, and (portrait) the gear. The nav bar is hidden.
    private var header: some View {
        let state = state
        let status = PlayerHeader.status(state)
        return HStack(spacing: 10) {
            if isPushed {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.backward").font(.body.weight(.semibold))
                        .frame(width: 40, height: 40).background(tones.quietFill, in: Circle()).tapTarget()
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }
            Circle().fill(dotColor(status)).frame(width: 9, height: 9).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(status.word).font(.headline)
                Text(PlayerHeader.line(state)).font(.subheadline).secondaryText().lineLimit(1).minimumScaleFactor(0.8)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if !isLandscapePhone { settingsButton }
        }
        .foregroundStyle(tones.primary)
        .frame(minHeight: 44)
    }

    private var settingsButton: some View {
        Button { sheet = .settings } label: {
            Image(systemName: "gearshape").font(.body.weight(.semibold))
                .frame(width: 40, height: 40).background(tones.quietFill, in: Circle()).tapTarget()
        }
        .buttonStyle(.plain)
        .foregroundStyle(tones.primary)
        .accessibilityLabel("Settings")
    }

    private func dotColor(_ status: PlayerHeader.Status) -> Color {
        switch status {
        case .playing: Color(Palette.meter(.green, mode: mode == .system ? .dark : mode))
        case .preview: tones.info
        case .paused, .ready: tones.secondary
        }
    }

    /// What the start flow says about this screen's switch (#124), in the alert slot above the Restore banner, in the
    /// warning colors. Portrait shows all of it; a landscape iPhone, where the meters have little height, two lines.
    @ViewBuilder private var switchNotice: some View {
        if let notice = PlayerNotice.line(state) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").accessibilityHidden(true)
                Text(notice)
                    .lineLimit(isLandscapePhone ? 2 : nil)
                    .minimumScaleFactor(isLandscapePhone ? 0.8 : 1)
                    .fixedSize(horizontal: false, vertical: !isLandscapePhone)
                Spacer(minLength: 0)
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(tones.text(.alertWarning))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(tones.fill(.alertWarning), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    /// What the Mixer sheet lists: the hand-set USB returns and what won't play (#65).
    private var mixerSheet: MixerSheet {
        let state = state
        return MixerSheet(stems: content.stems.map { .init(name: $0.name, channels: $0.usbChannels) }, outputs: state.outputs,
                          mixerSetUp: state.mixer != nil, previewMixing: state.previewMixing)
    }

    private var meters: some View {
        GeometryReader { geometry in
            let previewLine = isCurrent && player.snapshot.previewMixing
            if LaneNameBand.shows(isFolder: content.isFolder, lanes: lanes) {
                // A Folder of Stems: the numbers on the grid, the names in a band under it (#67).
                let layout = MeterLaneLayout(channelCount: lanes.count, availableWidth: geometry.size.width)
                let size = LaneNameBand.pointSize(laneWidth: layout.laneWidth)
                let band = LaneNameBand.height(names: LaneNameBand.labels(lanes).map(\.name), pointSize: size)
                VStack(spacing: 4) {
                    VStack(spacing: LaneNameBand.gapUnderNumbers) {
                        MeterGrid(model: isCurrent ? player.meterModel : idleMeters, sources: [], compact: true)
                            .overlay { LaneMarks(lanes: lanes, outputs: isCurrent ? player.snapshot.output?.channelCount : nil) }
                        LaneNameBandView(lanes: lanes, pointSize: size).frame(height: band)
                    }
                    if previewLine { previewNote }
                }
            } else {
                VStack(spacing: 4) {
                    takeMeters
                    if previewLine { previewNote }
                }
            }
        }
        .padding(.horizontal, isLandscapePhone ? 0 : 16)
        .frame(maxHeight: .infinity)
    }

    /// The blue line under the meters in the preview (#65): every Stem is heard, mixed down.
    private var previewNote: some View {
        let sides = player.snapshot.output?.channelCount == 1 ? "mono" : "stereo"
        let count = content.stems.count
        return VStack(spacing: 4) {
            Rectangle().fill(tones.info).frame(height: 1)
            Label("All \(count) Stem\(count == 1 ? "" : "s") mixed to \(sides), for prep", systemImage: "arrow.triangle.merge")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tones.info)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    /// A Take's meters, with ShowKit's name chips (#53).
    private var takeMeters: some View {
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
    }

    /// Each lane's label: the Stem's name on its Mixer color, or a dash where there's no Stem.
    private var sources: [Source] {
        lanes.map { lane in
            Source(name: lane.name ?? "", color: content.colors[lane.channel] ?? (lane.name == nil ? .off : MixerColor(hue: .white, inverted: false)),
                   hasMixerName: lane.name != nil)
        }
    }

    private var seconds: Double {
        guard isCurrent else { return 0 }
        return scrubFrame.map { Double($0) / player.sampleRate } ?? player.seconds
    }
    private var length: Double { isCurrent && player.lengthSeconds > 0 ? player.lengthSeconds : content.lengthSeconds }

    private func clockText(size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(clock(seconds)).font(.system(size: size, weight: .semibold)).monospacedDigit()
            // A Folder of Stems' length is known only once it loads: no "of 0:00" before then (UX-18).
            if length > 0 {
                Text("of \(clock(length))").font(.subheadline).monospacedDigit().secondaryText()
            }
        }
        .foregroundStyle(tones.primary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(length > 0 ? "Position \(clock(seconds)) of \(clock(length))" : "Position \(clock(seconds))")
    }

    private func clockRow(size: CGFloat) -> some View {
        clockText(size: size).frame(maxWidth: .infinity)
    }

    /// "Saturday Show · Take 2" with a tinted Markers or Channels link.
    private var contextRow: some View {
        HStack {
            Text(content.contextLine).font(.subheadline).foregroundStyle(tones.primary).lineLimit(1)
            Spacer()
            if content.markers.isEmpty {
                Button { sheet = .channels } label: { Label("Channels", systemImage: "list.bullet").tapTarget() }
                    .font(.subheadline.weight(.medium))
            } else {
                Button { sheet = .markers } label: { Label("Markers", systemImage: "list.bullet").tapTarget() }
                    .font(.subheadline.weight(.medium))
            }
        }
        .frame(maxWidth: 560)
    }

    private func tap(_ kind: PlayerChip.Kind) {
        switch kind {
        case .mixer, .handSet, .routing: sheet = .mixer
        case .stems, .wontPlay: sheet = .channels
        case .previewOn: player.setPreview(false)
        case .previewOff: player.setPreview(true)
        }
    }

    private func play() {
        if isCurrent, !player.isPlaying {
            // Paused: after a Restore, or with a Mixer set up since it loaded, the switch is offered again (#166,
            // #167). The read awaits the network, so it resumes only this item, and only if still paused.
            let player = player
            Task {
                await flow.playAgain(content.folder, stems: content.stems.map(\.usbChannels), outputs: player.outputsBeforePlay()) {
                    if player.takeFolder == content.folder, !player.isPlaying { player.togglePause() }
                }
            }
        } else if isCurrent {
            player.togglePause()
        } else {
            player.asked(for: content)
            start()
        }
    }
}

/// What opens over the player screen.
enum PlayerSheet: String, Identifiable {
    case settings, mixer, channels, markers
    var id: String { rawValue }
}

/// One line of chips (#67), as on ShowRecorder's record screen: quiet when fine, filled when something needs doing.
/// Every chip has an icon and words, so none relies on color; at accessibility text sizes they go icon-only.
struct PlayerStatusStrip: View {
    let chips: [PlayerChip]
    let tap: (PlayerChip.Kind) -> Void
    @Environment(\.appearanceMode) private var mode
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 8) {
            ForEach(chips) { chip in
                Button { tap(chip.kind) } label: {
                    HStack(spacing: 6) {
                        Image(systemName: icon(chip.kind))
                        if !typeSize.isAccessibilitySize { Text(chip.text).lineLimit(1).minimumScaleFactor(0.7) }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(foreground(chip.tone))
                    .background(background(chip.tone), in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(chip.text)
                .accessibilityHint(hint(chip.kind))
            }
        }
    }

    private func icon(_ kind: PlayerChip.Kind) -> String {
        switch kind {
        case .mixer: "slider.vertical.3"
        case .handSet: "exclamationmark.triangle.fill"
        case .routing: "arrow.left.arrow.right"
        case .stems: "list.bullet"
        case .wontPlay: "speaker.slash.fill"
        case .previewOn, .previewOff: "arrow.triangle.merge"
        }
    }

    private func hint(_ kind: PlayerChip.Kind) -> String {
        switch kind {
        case .mixer, .routing: "Opens the Mixer"
        case .handSet: "Opens the USB returns to set on the mixer"
        case .stems, .wontPlay: "Opens the channels"
        case .previewOn: "Turns the preview off"
        case .previewOff: "Turns the preview on"
        }
    }

    private func foreground(_ tone: PlayerChip.Tone) -> Color {
        let tones = Tones(mode: mode)
        switch tone {
        case .quiet: return tones.primary
        case .warning: return tones.text(.chipAttention)
        case .info: return tones.text(.alertInfo)
        }
    }

    private func background(_ tone: PlayerChip.Tone) -> Color {
        let tones = Tones(mode: mode)
        switch tone {
        case .quiet: return tones.quietFill
        case .warning: return tones.fill(.chipAttention)
        case .info: return tones.fill(.alertInfo)
        }
    }
}

/// What the player draws over ShowKit's meter grid (#25): a veil over channels with no Stem, a mark on Stems the
/// interface has no output for, and a bracket joining a stereo pair. Laid out with the grid's own `MeterLaneLayout`,
/// so each sits on its lane.
private struct LaneMarks: View {
    let lanes: [MeterLane]
    let outputs: Int?
    @Environment(\.appearanceMode) private var mode
    private var tones: Tones { Tones(mode: mode) }

    var body: some View {
        GeometryReader { geometry in
            let layout = MeterLaneLayout(channelCount: lanes.count, availableWidth: geometry.size.width)
            let width = layout.laneWidth
            let step = width + layout.spacing
            let total = Double(lanes.count) * width + Double(max(lanes.count - 1, 0)) * layout.spacing
            let start = (geometry.size.width - total) / 2
            ForEach(lanes, id: \.channel) { lane in
                let x = start + Double(lane.channel - 1) * step
                if lane.kind == .empty {
                    // An empty channel: the track at 35%, the number dim.
                    Rectangle()
                        .fill(tones.background.opacity(0.65))
                        .frame(width: width, height: geometry.size.height)
                        .position(x: x + width / 2, y: geometry.size.height / 2)
                }
                if lane.kind == .unplayable {
                    // Won't play (#65: only real ones): a hatched track and an orange speaker.slash, so it isn't color alone.
                    Rectangle()
                        .fill(tones.background.opacity(0.45))
                        .overlay(Hatch().stroke(Color(Palette.meter(.orange, mode: mode == .system ? .dark : mode)).opacity(0.7), lineWidth: 1.5))
                        .clipped()
                        .frame(width: width, height: geometry.size.height - 4)
                        .position(x: x + width / 2, y: geometry.size.height / 2)
                    Image(systemName: "speaker.slash.fill")
                        .font(.system(size: min(11, max(width - 2, 6))))
                        .foregroundStyle(Color(Palette.meter(.orange, mode: mode == .system ? .dark : mode)))
                        .frame(width: max(width, 12))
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
                    .stroke(tones.primary, lineWidth: 2)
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
        let mixed = lanes.filter { $0.kind == .inMix }.map(\.channel)
        if !mixed.isEmpty { parts.append("Channel\(mixed.count == 1 ? "" : "s") \(PlaybackStatus.ranges(mixed)) in the preview mix.") }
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

    @Environment(\.colorScheme) private var colorScheme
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
                        .opacity(lane.kind == .playing || lane.kind == .inMix ? 1 : 0.5)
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
            .foregroundStyle(color.chipText(on: colorScheme))
            .background(color.inverted ? color.swiftUIColor : Color.screenBackground.opacity(0.85), in: RoundedRectangle(cornerRadius: 3))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(color.swiftUIColor.opacity(0.6)))
    }

    private var spoken: String {
        lanes.compactMap { lane in lane.name.map { "Channel \(lane.channel), \($0)." } }.joined(separator: " ")
    }
}

/// Diagonal lines across a won't-play lane.
private struct Hatch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        var y = -rect.width
        while y < rect.height {
            path.move(to: CGPoint(x: 0, y: y + rect.width))
            path.addLine(to: CGPoint(x: rect.width, y: y))
            y += 7
        }
        return path
    }
}

/// The Markers as 44 pt chips with a yellow flag, each a jump; the one playing is filled and scrolls to the gutter.
/// While the playhead is dragged, the one under the scrub position is (#81).
private struct MarkerStrip: View {
    let markers: [Player.NamedMarker]
    let player: Player
    let isCurrent: Bool
    /// Where a drag on the progress line would land, while it moves.
    var scrubFrame: Int?
    /// The landscape column: the chips stacked.
    var vertical = false
    @Environment(\.appearanceMode) private var mode

    var body: some View {
        let rate = isCurrent ? player.sampleRate : 48_000
        let position = isCurrent ? player.snapshot.position : 0
        let here = TransportRules.markerHighlighted(markers: markers.map(\.position), position: position, scrubFrame: scrubFrame)
        let tones = Tones(mode: mode)
        ScrollViewReader { reader in
            ScrollView(vertical ? .vertical : .horizontal, showsIndicators: false) {
                let chips = ForEach(Array(markers.enumerated()), id: \.offset) { index, marker in
                    Button {
                        player.jump(toFrame: marker.position)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "flag.fill").foregroundStyle(index == here ? Color.black : tones.flag)
                            Text(marker.name.isEmpty ? "Marker" : marker.name).font(.callout.weight(.semibold)).lineLimit(1)
                            Text(clock(Double(marker.position) / rate)).font(.callout).monospacedDigit()
                                .foregroundStyle(index == here ? Color.black.opacity(0.7) : tones.secondary)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .frame(maxWidth: vertical ? .infinity : nil, alignment: .leading)
                        .foregroundStyle(index == here ? Color.black : tones.primary)
                        .background(index == here ? tones.flag : tones.quietFill, in: RoundedRectangle(cornerRadius: 10))
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .disabled(!isCurrent)
                    .accessibilityLabel("Jump to \(marker.name.isEmpty ? "Marker" : marker.name), \(clock(Double(marker.position) / rate))")
                    .accessibilityAddTraits(index == here ? .isSelected : [])
                    .id(index)
                }
                if vertical {
                    VStack(spacing: 6) { chips }
                } else {
                    HStack(spacing: 8) { chips }
                }
            }
            // A side gutter inside the scroll (#53): the first and last chips scroll fully into view, and the playing one
            // lines up at the gutter.
            .contentMargins(.horizontal, vertical ? 0 : 16, for: .scrollContent)
            .frame(maxHeight: vertical ? .infinity : 44)
            .onChange(of: here) { _, index in
                if let index { withAnimation { reader.scrollTo(index, anchor: vertical ? .top : .leading) } }
            }
            // It is taken out while a Show link's banner shows: back, it starts at the current Marker.
            .onAppear {
                if let here { reader.scrollTo(here, anchor: vertical ? .top : .leading) }
            }
        }
    }
}

/// The progress line under the Markers (#67): where playback is, with a tick at each Marker. Drag the head, or tap the
/// line, to jump (#75): while dragging, the head and the clock follow the finger, snapping to a Marker tick within 8 pt
/// (with a light tap on iPhone); the jump happens on release. For VoiceOver it's an adjustable element, 10 s a swipe.
private struct MarkerProgress: View {
    let content: PlayerContent
    let player: Player
    let isCurrent: Bool
    @Binding var scrubFrame: Int?
    /// How far the 44 pt touch area reaches past the 14 pt line into the stack's spacing above and below, so the line
    /// takes no more room than its spacing allows.
    var overhang: CGFloat = 0
    /// A Show link's banner covers the line (`PlayerScreen.linkBanner`). The line then takes no touches, so a drag
    /// under way never ends; covering it drops the drag, so the clock follows playback again.
    var covered = false
    @State private var touch: PlayheadScrub.Touch?
    /// The Marker a drag has snapped to, for the haptic.
    @State private var snapped: Int?
    @Environment(\.appearanceMode) private var mode

    private var rate: Double { isCurrent ? player.sampleRate : 48_000 }
    private var length: Int { Int((isCurrent && player.lengthSeconds > 0 ? player.lengthSeconds : content.lengthSeconds) * rate) }
    private var markers: [Int] { content.markers.map(\.position) }
    private var position: Int { scrubFrame ?? (isCurrent ? player.snapshot.position : 0) }

    var body: some View {
        let tones = Tones(mode: mode)
        let length = length
        let share = TransportRules.progress(position: position, length: length)
        let ticks = TransportRules.ticks(markers: markers, length: length)
        let knob: CGFloat = touch?.isDrag == true ? 20 : 12
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(tones.quietFill).frame(height: 4)
                Capsule().fill(tones.primary).frame(width: max(width * share, 0), height: 4)
                ForEach(Array(ticks.enumerated()), id: \.offset) { _, tick in
                    Rectangle().fill(tones.flag).frame(width: 2, height: 12).offset(x: min(width * tick, width - 2))
                }
                Circle().fill(tones.primary).frame(width: knob, height: knob)
                    .offset(x: min(max(width * share - knob / 2, 0), width - knob))
            }
            .frame(height: 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { drag in moved(from: drag.startLocation.x, to: drag.location.x, width: width) }
                .onEnded { drag in released(from: drag.startLocation.x, at: drag.location.x, width: width) })
        }
        .frame(height: 14 + 2 * 15)
        .padding(.vertical, -overhang)
        .accessibilityElement()
        .accessibilityLabel("Position")
        .accessibilityValue(PlayheadScrub.spoken(position: position, length: length, sampleRate: rate))
        .accessibilityAdjustableAction { direction in
            guard isCurrent else { return }
            switch direction {
            case .increment: player.jump(toFrame: PlayheadScrub.step(position: position, forward: true, sampleRate: rate, length: length))
            case .decrement: player.jump(toFrame: PlayheadScrub.step(position: position, forward: false, sampleRate: rate, length: length))
            @unknown default: break
            }
        }
        #if os(iOS)
        .sensoryFeedback(.impact(weight: .light), trigger: snapped) { _, new in new != nil }
        #endif
        .onChange(of: covered) { _, covered in
            guard covered else { return }
            touch = nil
            scrubFrame = nil
            snapped = nil
        }
    }

    private func moved(from start: CGFloat, to x: CGFloat, width: CGFloat) {
        guard isCurrent, !covered else { return }
        var now = touch ?? PlayheadScrub.Touch(startX: start)
        now.move(to: x)
        touch = now
        let preview = now.preview(width: width, length: length, markers: markers)
        scrubFrame = preview?.frame
        snapped = preview?.marker
    }

    private func released(from start: CGFloat, at x: CGFloat, width: CGFloat) {
        defer {
            touch = nil
            scrubFrame = nil
            snapped = nil
        }
        guard isCurrent, !covered else { return }
        let target = (touch ?? PlayheadScrub.Touch(startX: start)).release(at: x, width: width, length: length, markers: markers)
        player.jump(toFrame: target.frame)
    }
}

/// ShowRecorder's transport row (#67): Start, the previous Marker, an 88 pt Play with Record's ring, the next Marker.
/// Every target is 64 pt or larger; with no Markers the Marker jumps become -10 s / +10 s skips in place (#68), so Play
/// never moves.
private struct TransportRow: View {
    let player: Player
    let isCurrent: Bool
    let isReading: Bool
    let jumps: TransportRules.MarkerJumps
    let play: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            TransportButtons.start(player: player, enabled: isCurrent, size: 64, caption: true)
            Spacer(minLength: 4)
            TransportButtons.previous(player: player, jumps: jumps, size: 64, caption: true)
            Spacer(minLength: 4)
            PlayButton(player: player, isCurrent: isCurrent, isReading: isReading, size: 88, play: play)
            Spacer(minLength: 4)
            TransportButtons.next(player: player, jumps: jumps, size: 64, caption: true)
        }
    }
}

/// The landscape column's transport (#67): three 60 pt jumps over a 72 pt Play.
private struct TransportColumn: View {
    let player: Player
    let isCurrent: Bool
    let isReading: Bool
    let jumps: TransportRules.MarkerJumps
    let play: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                TransportButtons.start(player: player, enabled: isCurrent, size: 60, caption: false)
                TransportButtons.previous(player: player, jumps: jumps, size: 60, caption: false)
                TransportButtons.next(player: player, jumps: jumps, size: 60, caption: false)
            }
            PlayButton(player: player, isCurrent: isCurrent, isReading: isReading, size: 72, play: play)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Play/Pause in Record's place: a ring around a disc, as ShowRecorder's `RecordButtonLabel`.
private struct PlayButton: View {
    let player: Player
    let isCurrent: Bool
    let isReading: Bool
    let size: CGFloat
    let play: () -> Void
    @Environment(\.appearanceMode) private var mode

    var body: some View {
        let tones = Tones(mode: mode)
        let playing = isCurrent && player.isPlaying
        Button(action: play) {
            ZStack {
                Circle().strokeBorder(tones.secondary, lineWidth: 4)
                Circle().fill(tones.primary).frame(width: size * 0.77, height: size * 0.77)
                if isReading {
                    ProgressView().tint(tones.background)
                } else {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: size * 0.32, weight: .bold))
                        .foregroundStyle(tones.background)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(isReading)
        .accessibilityLabel(playing ? "Pause" : "Play")
    }
}

/// The round jumps either side of Play: Start in a quiet circle, the Marker jumps in `MarkerButtonLabel`'s yellow at 20%,
/// and the skips that take their place with no Markers in a quiet circle like Start.
private enum TransportButtons {
    @MainActor
    static func start(player: Player, enabled: Bool, size: CGFloat, caption: Bool) -> some View {
        JumpButton(symbol: "backward.end.fill", caption: caption ? "Start" : nil, label: "Jump to the start", marker: false,
                   enabled: enabled, size: size) { player.jumpToStart() }
    }

    /// The previous Marker, or with no Markers a skip back 10 s (#68).
    @MainActor @ViewBuilder
    static func previous(player: Player, jumps: TransportRules.MarkerJumps, size: CGFloat, caption: Bool) -> some View {
        if case .skips(let live) = jumps {
            JumpButton(symbol: "gobackward.10", caption: caption ? "−10 s" : nil, label: "Back 10 seconds", marker: false,
                       enabled: live, size: size) { player.skip(seconds: -skipSeconds) }
        } else {
            JumpButton(symbol: "backward.fill", caption: caption ? "Marker" : nil, label: "Previous Marker", marker: true,
                       enabled: jumps == .live, size: size) { player.previousMarker() }
        }
    }

    /// The next Marker, or with no Markers a skip forward 10 s (#68).
    @MainActor @ViewBuilder
    static func next(player: Player, jumps: TransportRules.MarkerJumps, size: CGFloat, caption: Bool) -> some View {
        if case .skips(let live) = jumps {
            JumpButton(symbol: "goforward.10", caption: caption ? "+10 s" : nil, label: "Forward 10 seconds", marker: false,
                       enabled: live, size: size) { player.skip(seconds: skipSeconds) }
        } else {
            JumpButton(symbol: "forward.fill", caption: caption ? "Marker" : nil, label: "Next Marker", marker: true,
                       enabled: jumps == .live, size: size) { player.nextMarker() }
        }
    }

    /// How far a skip goes, as in ShowRecorder's Take play bar.
    static let skipSeconds: Double = 10
}

private struct JumpButton: View {
    let symbol: String
    let caption: String?
    let label: String
    let marker: Bool
    let enabled: Bool
    let size: CGFloat
    let action: () -> Void
    @Environment(\.appearanceMode) private var mode

    var body: some View {
        let tones = Tones(mode: mode)
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.34, weight: .semibold))
                    .foregroundStyle(marker ? tones.flag : tones.primary)
                    .frame(width: size, height: size)
                    .background(marker ? tones.flag.opacity(mode == .sunlight ? 0.25 : 0.2) : tones.quietFill, in: Circle())
                if let caption {
                    Text(caption).font(.caption).secondaryText()
                }
            }
            // The whole column is the target: 60 pt or more, with the caption.
            .frame(minWidth: 64, minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

/// The channels, from the chips and the Channels link (#67): what each plays, and the status the screen used to print.
private struct ChannelsSheet: View {
    let content: PlayerContent
    let lanes: [MeterLane]
    let status: String?
    let edit: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // First, so it isn't below the fold on an iPhone (UX-14).
                if let edit {
                    Section { Button("Edit channels", action: edit) }
                }
                if let status {
                    Section { Text(status).font(.callout) }
                }
                Section {
                    ForEach(lanes.filter { $0.name != nil }, id: \.channel) { lane in
                        HStack {
                            Text("\(lane.channel)").monospacedDigit().frame(minWidth: 28, alignment: .leading)
                            // A stereo Stem is on two rows: say which side each is (UX-24).
                            Text((lane.name ?? "") + (lane.pair == .left ? " (left)" : lane.pair == .right ? " (right)" : ""))
                            Spacer()
                            switch lane.kind {
                            case .unplayable: Label("Won't play", systemImage: "speaker.slash.fill").labelStyle(.titleAndIcon).warningText()
                            case .inMix: Text("In the preview mix").secondaryText()
                            case .playing, .empty: EmptyView()
                            }
                        }
                        .font(.callout)
                    }
                }
            }
            .navigationTitle("Channels")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .appearanceRoot()
    }
}

/// A Take's Markers, from the Markers link: each a jump.
private struct MarkersSheet: View {
    let markers: [Player.NamedMarker]
    let player: Player
    let isCurrent: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(Array(markers.enumerated()), id: \.offset) { _, marker in
                Button {
                    player.jump(toFrame: marker.position)
                    dismiss()
                } label: {
                    LabeledContent(marker.name.isEmpty ? "Marker" : marker.name,
                                   value: clock(Double(marker.position) / (isCurrent ? player.sampleRate : 48_000)))
                }
                .disabled(!isCurrent)
            }
            .navigationTitle("Markers")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .appearanceRoot()
    }
}

extension View {
    /// Warning text on a sheet, 4.5:1 or better in every appearance.
    func warningText() -> some View { modifier(WarningText()) }
}

private struct WarningText: ViewModifier {
    @Environment(\.appearanceMode) private var mode
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content.foregroundStyle(Color(Palette.inlineText(.warning, mode: mode, systemDark: scheme == .dark)))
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

/// A Folder of Stems' names, written up a band under the lanes (#67): one per Stem, centered on a stereo pair, at
/// `min(13, lane width − 1)` pt, hanging from the band's top, cut with an ellipsis past the band. Placed with the grid's own `MeterLaneLayout`.
private struct LaneNameBandView: View {
    let lanes: [MeterLane]
    let pointSize: Double
    @Environment(\.appearanceMode) private var mode

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let layout = MeterLaneLayout(channelCount: lanes.count, availableWidth: width)
            let room = LaneNameBand.nameRoom(bandHeight: height)
            ForEach(LaneNameBand.labels(lanes), id: \.firstChannel) { label in
                let start = LaneNames.laneStart(label.firstChannel - 1, layout: layout, width: width)
                let span = Double(label.laneCount) * layout.laneWidth + Double(label.laneCount - 1) * layout.spacing
                Text(label.name)
                    .font(.system(size: pointSize, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundStyle(Tones(mode: mode).primary)
                    // Written up the lane, hanging from the band's top: the end of the line, turned up, meets the numbers.
                    .frame(width: room.upperBound - room.lowerBound, height: pointSize * LaneNames.lineHeightPerPoint,
                           alignment: .trailing)
                    .rotationEffect(.degrees(-90))
                    .position(x: start + span / 2, y: (room.lowerBound + room.upperBound) / 2)
                    .opacity(label.dimmed ? 0.55 : 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LaneNameBand.labels(lanes).map { label in
            label.laneCount == 2 ? "Channels \(label.firstChannel) and \(label.firstChannel + 1), \(label.name)."
                : "Channel \(label.firstChannel), \(label.name)."
        }.joined(separator: " "))
    }
}

/// The Mixer, from its chips (#65, #67): with no Mixer on an interface past 2 outputs, the USB returns to set by hand in
/// two columns; the Stems past the outputs; then setting up the Mixer.
private struct MixerSheetView: View {
    let routing: MixerRouting
    let sheet: MixerSheet
    let channels: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if !sheet.handSet.isEmpty {
                    Section {
                        LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                                  alignment: .leading, spacing: 10) {
                            ForEach(sheet.handSet, id: \.channels) { row in
                                HStack(spacing: 8) {
                                    Text(row.channels).font(.callout.weight(.bold)).monospacedDigit()
                                    Text(row.name).font(.callout).lineLimit(1).minimumScaleFactor(0.8)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .padding(.vertical, 4)
                    } header: {
                        Text("Set these to USB on the mixer")
                    } footer: {
                        Text("No mixer is set up, so nothing was switched.")
                    }
                }
                if let wontPlay = sheet.wontPlay {
                    Section {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "speaker.slash.fill").warningText()
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(wontPlay.channels) won't play").font(.callout.weight(.semibold))
                                Text("\(ListFormatter.localizedString(byJoining: wontPlay.names)) \(wontPlay.names.count == 1 ? "is" : "are") past the outputs.")
                                    .font(.footnote).secondaryText()
                            }
                            Spacer()
                            Button("Channels", action: channels)
                        }
                    }
                }
                if !sheet.handSet.isEmpty {
                    Section {} footer: {
                        Text("Set up the mixer below: with its address, SoundcheckPlayer switches these for you and puts them back after.")
                    }
                }
                MixerInputsSections(routing: routing)
                MixerAddressSections(routing: routing)
            }
            .formStyle(.grouped)
            .navigationTitle("Mixer")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .appearanceRoot()
    }
}

/// The bar at the foot of the Take and folder lists (#67): what's loaded, playing or paused, with Play/Pause; a tap
/// goes back to its player screen. Play on a paused item goes through the start flow as on the player screen (#222).
struct MiniPlayerBar: View {
    let player: Player
    let routing: MixerRouting
    @Environment(\.appearanceMode) private var mode
    /// This bar's Play is reading or asking, so its dialog shows the question. Lists under a pushed screen keep their
    /// bar, so the others leave it alone.
    @State private var asking = false

    var body: some View {
        if player.nowPlaying.shows(loaded: player.takeFolder), let content = player.nowPlaying.content {
            let tones = Tones(mode: mode)
            let line = MiniPlayer.line(isPlaying: player.isPlaying, seconds: player.seconds,
                                       length: player.lengthSeconds > 0 ? player.lengthSeconds : content.lengthSeconds)
            HStack(spacing: 10) {
                NavigationLink {
                    PlayerScreen(content: content, player: player, routing: routing, start: {})
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "speaker.wave.2.fill").foregroundStyle(tones.info).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(content.title).font(.subheadline.weight(.semibold)).foregroundStyle(tones.primary).lineLimit(1)
                            Text(line).font(.footnote).monospacedDigit().secondaryText().lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(content.title), \(line)")
                .accessibilityHint("Opens the player")
                Button { play(content) } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(tones.primary)
                        .frame(width: 44, height: 44)
                        .background(tones.quietFill, in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(routing.flow.step == .reading(content.folder))
                .accessibilityLabel(player.isPlaying ? "Pause" : "Play")
            }
            .padding(.leading, 14)
            .padding(.trailing, 8)
            .padding(.vertical, 6)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 16)
            .padding(.bottom, 4)
            .modifier(StartDialog(flow: routing.flow, isActive: asking))
            .onChange(of: routing.flow.step) { _, step in
                if case .asking? = step {} else if case .reading? = step {} else { asking = false }
            }
        }
    }

    /// Pause, or a resume, at once. After a Restore or a Mixer set up since Play, the switch is offered first (#222).
    private func play(_ content: PlayerContent) {
        let flow = routing.flow
        guard !player.isPlaying, flow.playAgainReads else {
            player.togglePause()
            return
        }
        asking = true
        let player = player
        Task {
            await flow.playAgain(content.folder, stems: content.stems.map(\.usbChannels), outputs: player.outputsBeforePlay()) {
                if player.takeFolder == content.folder, !player.isPlaying { player.togglePause() }
            }
            if case .asking? = flow.step {} else { asking = false }
        }
    }
}

private extension View {
    /// A row under the Show link's banner: invisible but the same size, so nothing moves and the meters keep their
    /// height, out of VoiceOver's order and untappable, while the banner shows.
    func coveredByLinkBanner(_ shown: Bool) -> some View {
        opacity(shown ? 0 : 1).allowsHitTesting(!shown).accessibilityHidden(shown)
    }
}
