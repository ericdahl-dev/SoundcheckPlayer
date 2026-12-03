# SoundcheckPlayer player screen: design spec

Direction (Eric): "ShowRecorder looks great. It should look similar." Play takes Record's place. Mockups: `mockup.html` (panel R is ShowRecorder).

## Hierarchy

Top to bottom, as in `RecordScreen.portrait`:

1. **Header, 44 pt** (*`headerSummary`*): Back, a dot and word (Playing, Paused, Ready, Preview), and one line ("X18/XR18 · 18 out · 48 kHz"). A gear opens Settings (Mixer, Appearance). The nav bar is hidden.
2. **Status strip** (*`StatusStrip`*): Mixer, Routing and Stems chips. Quiet when fine, filled when action is needed; each opens a sheet.
3. **Alert slot** (*`AlertSlot`*): Restore, when needed.
4. **Meters** take all the height left.
5. **Marker strip and progress line**, for a Take with Markers only.
6. **Clock**: "4:31 of 12:08", 44 pt.
7. **Context row** (*the Show row*): "Saturday Show · Take 2" with a tinted "Markers" or "Channels" link.
8. **Transport.**

**Off the screen**: the Stems count line, the status paragraph, the Preview switch (now a chip), the hand-set list (now the Mixer sheet), the conversion note (now in the Channels sheet and VoiceOver) and "Edit channels" (now the chip and link).

## States

- **Playing into a Mixer**: green "Playing"; chips "Skeyelab XR18", "1-18 on USB", "16 Stems".
- **Preview on the speaker**: blue "Preview"; an info-filled "Preview on" chip (tap to turn off) and "No mixer". Every Stem lane moves.
- **No Mixer, interface over 2 outputs**: a warning-filled "Set USB by hand" chip. It opens the Mixer sheet: the list in two columns, then "Set up the mixer". With 2 outputs or fewer, or in preview, the chip is hidden (#65).
- **Restore pending**: the yellow banner in the alert slot (#36).
- **Past the outputs, preview off**: a warning-filled "4 won't play" chip opens Channels. Where the preview is offered, a "Preview off" chip sits beside it.
- **Folder of Stems**: no Marker strip. The Marker jumps dim to 40% but stay in place, so Play never moves.
- **Take with Markers**: the strip, Marker ticks on the progress line, and live jumps.

## Meters

- **Grid and widths**: ShowKit `MeterGrid` and `MeterLaneLayout` unchanged. On iPhone portrait (361 pt), 16 lanes are 18 pt, 22 are 13 pt, and 32 are 9.6 pt with 2 pt gaps. Beside the landscape column (about 560 pt), 32 lanes are 14 pt. On iPad (764 pt), 22 lanes are 31 pt and 32 are 20 pt.
- **Names on Takes**: ShowKit's chips under the numbers, with Mixer colors, as in ShowRecorder.
- **Names on Folders**: a name band 3 pt under the numbers. Names run up the lane at `min(13, laneWidth − 1)` pt, one per stereo pair centered on the pair, each hanging from the top of the band so a short name still touches its lane. The band is as tall as the longest name, 64-110 pt, then the name gets an ellipsis. Display names drop the number prefix and split words ("02_Percussion1" becomes "Percussion 1"). This replaces `LaneNameMarks`.
- **In the preview mix**: drawn as playing, since it is heard. A blue line under the band reads "All 13 Stems mixed to stereo, for prep".
- **Won't play**: a hatched track, an orange `speaker.slash` and number, and the name at 55%.
- **Empty channel**: the track at 35% and a dim number.
- **Stereo pair**: a bracket above both lanes.

## Transport and Markers

- **Row**: Start, previous Marker, Play/Pause, next Marker.
  - Play is 88 pt: a ring around a disc (*`RecordButtonLabel`*).
  - The jumps are 64 pt circles. Marker jumps take *`MarkerButtonLabel`*'s yellow at 20% (amber in Sunlight). Each has a caption.
- **Marker strip**: 44 pt chips with a yellow flag. The one playing is filled and scrolls to the gutter. Under it, a progress line with Marker ticks, display only.
- **Landscape**: as in ShowRecorder, a pinned 44 pt top row, meters at full height, and a 216 pt column: clock, Markers, three 60 pt jumps, and Play at 72 pt. It respects `transportLeading`.
- **iPad and Mac**: portrait, with the transport at most 560 pt wide.

## Type, spacing, color

- **Appearance**: ShowKit Appearance via `AppearanceRoot` on every screen and sheet, with a Dark/Sunlight/System picker in Settings.
- **Fills**: `Palette.pair` warning for problems and Restore, info for Preview.
- **Type**: SF. Headline 17, subline 15, chips 14, clock 44 tabular. 16 pt sides, 12 pt gaps.

## Accessibility

- **Dynamic Type**: capped at `.xxLarge`, as on the record screen. Above that, the chips go icon-only and the transport wraps.
- **VoiceOver**: chips say their state and target. Lanes say "in the preview mix" or "won't play".
- **Contrast**: Palette pairs are 4.5:1 or better, and won't play also has an icon and a hatch.
- **Targets**: transport 60 pt or larger, everything else 44 pt.

## Views to change

- **`PlayerScreen`**: the new stack, and the landscape from `RecordScreen.landscape`.
- **`PlayerHeader`**: slimmed down, plus a new `PlayerStatusStrip`. The status text, `Toggle`, routing row and notice go.
- **`MixerView`**: becomes `MixerSheet`, with the hand-set list.
- **`LaneMarks`**: hatch, dim, and the in-mix state.
- **`LaneNameMarks`**: becomes `LaneNameBand`.
- **A new `StemDisplayName` rule**: in StemFolder, test-first.
- **`MarkerStrip`** and **`TransportBar`**: plus `MarkerProgress`.
- **`StemFolderView`**: loses "Edit channels".
- **`ContentView`**: the gear and `AppearanceRoot`.
- **`TakesView` and `TakeRow`**: Palette colors, and a mini player bar.
- **`RestoreBanner`**: the Palette pair.
- **ShowKit**: no change is required. Optionally, add `MeterGrid(names: .band)` so ShowRecorder can use the band; that is a ShowKit release.
- **The #65 lane rule** (`.inMix`, per-Stem levels) stays real-time safe.

## Decisions (Eric, 2026-12-02)

- Approved: build to this spec, as a sibling of ShowRecorder's record screen.
- Folder of Stems names: a band under the lanes, one per stereo pair, cleaned up. Kept in SoundcheckPlayer for now; ShowKit's MeterGrid is unchanged.
- Marker buttons on a folder with no Markers: dimmed in this build. Turning them into −10 s / +10 s is a follow-up.
- A mini player bar in the Take and folder lists leads back to what's playing.
- Mockups: `mockup.html` here (static, open it in a browser), also published as a private page for Eric.
