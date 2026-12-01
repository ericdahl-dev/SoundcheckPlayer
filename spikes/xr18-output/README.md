# XR18 output spike (VirtualSoundcheck #13)

A throwaway app. It answers one question: does an iPhone send its own signal to each of an XR18's USB returns? Delete it once the answer is recorded on #13 and ShowRecorder #531.

## Build (on the Mac)

```bash
cd spikes/xr18-output
xcodegen
open XR18OutputSpike.xcodeproj
```

Pick Eric's iPhone (cable) and Run. Signing is automatic for team 5HR8E5CWR7, bundle ID `dev.ericdahl.VirtualSoundcheck.spike`.

## Test

1. Connect the XR18 to the iPhone over USB-C. Open the app; the Interface section shows the route, the maximum and used output count, and the sample rate.
2. On the XR18 (X-AIR Edit or its app), set channels 1-16 and Aux to their USB return sources.
3. Press Play. Output n repeats n beeps (1 kHz) and then a pause, so channel 5 shows 5 blips on its meter. Type a number to play one output alone.
4. Record on #13: what the app reported, which channels got their own pattern, and any that were missing or swapped.
