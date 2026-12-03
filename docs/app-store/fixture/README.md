# Screenshot fixture: generated audio, fine to ship

Everything here is made by [`scripts/make_fixture.py`](../../../scripts/make_fixture.py) from sine waves and seeded
noise. No recording, sample or third-party multitrack is in it, so it can appear in App Store screenshots, an App
Preview, the website and marketing. Run the script again and it writes the same files.

It replaces the Cambridge-MT test Stems ("Scarlett") in screenshots. Those are test material only: never copy them
here or show them in anything public.

## Saturday Show Stems (committed)

A band's export, as a Folder of Stems: a 120 BPM groove in C, ten bars, 20 seconds, the same length for every file.
The first two bars are keys, hat and click only; the full band plays from 0:04, the vocal from 0:06, and bar 10 is
the last hit.

| File | Channels | Peak |
|---|---|---|
| 01 Kick | mono | -12 dBFS |
| 02 Snare | mono | -13 dBFS |
| 03 Hat | mono | -24 dBFS |
| 04 OH | stereo | -22 dBFS |
| 05 Bass | mono | -20 dBFS |
| 06 Gtr | mono | -21 dBFS |
| 07 Keys | stereo | -21 dBFS |
| 08 Vox | mono | -19 dBFS |
| 09 BV | mono | -22 dBFS |
| 10 Click | mono | -24 dBFS |

Each Stem is scaled to its peak (`PEAKS` in `scripts/make_fixture.py`). The player's peak bar is green below -18 dBFS
and yellow from -18 to -6, so the meters sit mostly green around the middle, with the kick and snare touching yellow.

16-bit, 48 kHz FLAC, about 2.9 MB in all. The app plays FLAC (`StemFolderScan.audioExtensions`). The channel rules put
these on USB channels 1 to 12: "04 OH" is stereo and "05 Bass" is numbered right after it, so the numbers are read as
track order (#62) and each file follows the one before.

To write them again (needs macOS's `afconvert`):

```sh
python3 scripts/make_fixture.py stems
```

## Saturday Show, a ShowRecorder Show (made when needed)

The same groove as a ShowRecorder Show with Markers, in ShowRecorder's format: `Show.json`, and a folder per Take with
its `Take.json` and 24-bit 48 kHz WAV Stems on USB channels 1 to 12, named by the Mixer.

- **Take 01**, 40 seconds, one Marker: "Line check".
- **Take 02**, 2:40, a Marker per song: "Walk-in", "Song 1", "Song 2", "Song 3", "Outro".

It is about 330 MB, too big to commit, so it is written to a folder outside the repo:

```sh
python3 scripts/make_fixture.py take /tmp/fixture
```

Open it in a Debug build with `-previewTake /tmp/fixture` (see `App/DebugPreview.swift`).
