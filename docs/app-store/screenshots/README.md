# App Store screenshots

The frames planned in [`../listing.md`](../listing.md#screenshots), taken again at App Store sizes with the generated
fixture ([`../fixture/README.md`](../fixture/README.md)). No Cambridge-MT test Stems appear in any frame. Nothing here
has been uploaded to App Store Connect.

- **`iphone-6.9/`**: 1320 × 2868, the 6.9" iPhone set (iPhone 17 Pro Max Simulator, iOS 27.2).
- **`ipad-13/`**: 2064 × 2752, the 13" iPad set (iPad Pro 13-inch (M5) Simulator, iOS 27.2), since the app is built for
  iPad (`TARGETED_DEVICE_FAMILY: "1,2"`).

Every frame is portrait, in Dark unless its name says Sunlight. They are PNG with no alpha channel, as App Store Connect
requires. The status bar shows 9:41, full signal and a full battery that isn't charging. **Checked only in the
Simulator**, from a Debug build: the meters move to a silent fake interface (`-previewOutputs`), not a real XR18.

The captions' one source is [`captions.json`](captions.json), keyed by file name; the table below copies it. Change a
caption there first.


| # | File | Caption | What it shows |
|---|---|---|---|
| 1 | `01-playing-into-mixer-dark.png` | Play your show back into the mixer | Take 2 playing at 0:11, every Stem on its channel, with Mixer, "1-12 on USB" and "10 Stems" chips |
| 2 | `02-take-list-mini-player-dark.png` | Pick a Take, with its Markers | The Show's two Takes, with length, date and Markers, and Take 2 in the mini player |
| 3 | `03-jump-to-song-dark.png` | Jump straight to the song | The "Song 2" Marker tapped, playing about 10 seconds into it |
| 4 | `04-preview-on-speaker-dark.png` | Prep on your phone before the gig | Preview on: every Stem mixed to stereo on the phone's speaker, no mixer |
| 5 | `05-playing-into-mixer-sunlight.png` | Sunlight for a bright stage | Frame 1 in Sunlight |
| 6 | `06-take-list-mini-player-sunlight.png` | Keep browsing while it plays | Frame 2 in Sunlight |
| 7 | `07-folder-of-stems-dark.png` | Stems from any DAW, on the channels you choose | The Folder of Stems "Saturday Show Stems" playing, names under the meters |
| 8 | `08-restore-banner-dark.png` | Restore puts the mixer back | Paused, with the "Channels 1-12 are still playing from USB" banner and Restore |
| 9 | `09-hand-set-list-dark.png` | Or set USB by hand, from a list | No mixer set up: the Mixer sheet lists each channel to set to USB, with its Stem's name |
| 10 | `10-switch-to-usb-dark.png` | Switches the mixer to USB for you | Play pressed with a mixer set up: the app has read its inputs and asks "Switch Channels 1-12 to USB?" |

Frames 1 to 6 are the six the plan picked. Frame 3 is portrait now, not landscape, and frame 4 is on the current player
screen. Frames 7 to 10 are the four the plan suggested adding (open question 9). Ten is the App Store's limit per device, and
the upload order is set in App Store Connect, not by these numbers.

**Frame 10 needs a mixer that answers.** It was taken against ShowRecorder's mixer simulator
(`tools/mixer-sim/mixer_sim.py --scene tools/mixer-sim/scenes/xr18-band.json --bind 127.0.0.1`, in
ericdahl-dev/ShowRecorder) on the same Mac, over UDP on localhost: the app read channels 1-12's inputs from it and asked
to switch them. The Mixer chip would show 127.0.0.1, so the Debug argument `-previewMixerLabel 192.168.1.20` shows the
address the other frames use. Nothing was switched on a real mixer for this frame.

## Captioned set

`captioned/iphone-6.9/` and `captioned/ipad-13/` hold the same frames with the caption in a headline band above them,
for upload. They are made from the raw frames and `captions.json` by
[`scripts/caption_screenshots.swift`](../../../scripts/caption_screenshots.swift):

```sh
swift scripts/caption_screenshots.swift --test   # the layout, and that the table above matches captions.json
swift scripts/caption_screenshots.swift          # writes captioned/ again
```

Each frame is scaled down, with its shape kept, under a band in the system font (SF Pro Bold, as the app uses SF) on
the app's black. The output is the raw frame's pixel size (1320 × 2868 or 2064 × 2752), PNG with no alpha. The raw
frames are not changed. After a retake or a caption change, run it again.

## Source

All frames come from [`scripts/capture_screenshots.sh`](../../../scripts/capture_screenshots.sh), with the Take written by
`scripts/make_fixture.py take` and these Debug launch arguments (`App/DebugPreview.swift`):

| # | Launch arguments | Also |
|---|---|---|
| 1, 5 | `-previewTake <fixture> -previewTakeNumber 2 -previewOutputs 18 -previewInterfaceName X18/XR18 -mixerAddress 192.168.1.20 -previewAutoplay YES -appearanceMode dark` (or `sunlight`) | Pending switch set; taken 14 s after launch |
| 2, 6 | As 1, plus `-previewScreen takes` | Pending switch set; 14 s |
| 3 | As 1 | Pending switch set; "Song 2" tapped with idb at 3 s; taken 12 s later |
| 4 | `-previewTake <fixture> -previewTakeNumber 2 -previewOutputs 2 -previewInterfaceName Speaker -previewAutoplay YES -appearanceMode dark` | 14 s |
| 7 | `-previewFolder "docs/app-store/fixture/Saturday Show Stems" -previewOutputs 18 -previewInterfaceName X18/XR18 -mixerAddress 192.168.1.20 -previewAutoplay YES -appearanceMode dark` | Pending switch set; 14 s |
| 8 | As 1, plus `-previewPauseAfter 9` | Pending switch set; 12 s |
| 9 | `-previewTake <fixture> -previewTakeNumber 2 -previewOutputs 18 -previewInterfaceName X18/XR18 -previewAutoplay YES -previewSheet mixer -appearanceMode dark` | 14 s |
| 10 | `-previewTake <fixture> -previewTakeNumber 2 -previewOutputs 18 -previewInterfaceName X18/XR18 -mixerAddress 127.0.0.1 -previewMixerLabel 192.168.1.20 -previewStartFlow YES -previewAutoplay YES -appearanceMode dark` | The mixer simulator running on 127.0.0.1; no pending switch; 7 s |

"Pending switch set" means the script writes a saved switch of channels 1-12 to USB into the app's `pendingRestore`
default first, the way a real switch leaves it. That gives the "1-12 on USB" chip, and the Restore banner while paused.

To take them again:

1. Write the Take: `python3 scripts/make_fixture.py take /tmp/fixture`.
2. Build the Debug app for the Simulator (`xcodegen generate`, then `xcodebuild … -configuration Debug -destination
   'generic/platform=iOS Simulator'`) and install it on one booted Simulator.
3. On the iPad, set Settings › Multitasking & Gestures to **Full Screen Apps** first. Windowed apps put the app's name in
   the status bar and a resize corner in the frame.
4. `scripts/capture_screenshots.sh <udid> iphone|ipad /tmp/fixture <out folder>`.
5. Look at every frame. The meters move, so a frame can catch the Dynamic Island's now-playing pill (it shows in
   Sunlight); take that one again.

## What to know before uploading

- **The Mixer chip shows an address**, 192.168.1.20, as it does on a real device: the app keeps no name for a Mixer.
- **The interface name** is `X18/XR18`, the name an XR18 gives over USB, set with `-previewInterfaceName` (Debug only).
- **Frame 9 shows "X-Air mixer (XR18, MR18)"**, the app's own heading, and it stays. The XR18 has been tested on
  hardware (from an iPhone and a Mac), and a real MR18 since 2026-12-20 (the device that played into it was not
  recorded). No caption or listing text names the MR18.
- **Frame 4's header says "Preview"**: that is the feature it shows (Preview mixes to stereo), not the Debug preview.
- **iPad frame 8's meters** show the levels held at the pause, where the iPhone's are at rest. Both are what the app
  draws.
