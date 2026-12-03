#!/bin/bash
# Takes the App Store frames (docs/app-store/screenshots/README.md) in a booted Simulator, from a Debug build and the
# generated fixture (docs/app-store/fixture/README.md). Debug launch arguments are in App/DebugPreview.swift.
#
#   scripts/capture_screenshots.sh <simulator udid> <iphone|ipad> <fixture take folder> <out folder>
#
# Install the Debug app on the Simulator first. Frame 03 taps a Marker with idb (IDB=/path/to/idb to override).
# On the iPad, first set Settings > Multitasking & Gestures to Full Screen Apps: windowed apps put the app's name in the
# status bar and a resize corner on the screen.
# The meters move, so each frame is taken a fixed time into the groove, when the whole band plays.
set -euo pipefail

udid=$1 kind=$2 take=$3 out=$4
repo=$(cd "$(dirname "$0")/.." && pwd)
stems="$repo/docs/app-store/fixture/Saturday Show Stems"
app=dev.ericdahl.SoundcheckPlayer
idb=${IDB:-idb}
mkdir -p "$out"

# Apple's marketing status bar: 9:41 on Tue Jan 9 (the iPad shows the date), a full battery not charging, Wi-Fi.
# The time is in this Mac's time zone, which the Simulator shows.
zone=$(date +%z)
xcrun simctl status_bar "$udid" override --time "2007-01-09T09:41:00.000${zone:0:3}:${zone:3:2}" --dataNetwork wifi \
    --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100

# What a switch to USB leaves behind: channels 1-12 on USB, to be restored (MixerRouting's "pendingRestore").
pending=$(python3 -c '
import json
p = {"host": "192.168.1.20", "read": {"channels": {str(c): False for c in range(1, 13)}},
     "change": {"channels": {str(c): True for c in range(1, 13)}}, "readTrims": {"channels": {}}, "trimChange": {"channels": {}}}
print(json.dumps(p, separators=(",", ":")).encode().hex())')

# launch <with pending switch: yes|no> <args...>
launch() {
    local seeded=$1; shift
    xcrun simctl terminate "$udid" "$app" 2>/dev/null || true
    xcrun simctl spawn "$udid" defaults delete "$app" 2>/dev/null || true
    if [ "$seeded" = yes ]; then xcrun simctl spawn "$udid" defaults write "$app" pendingRestore -data "$pending"; fi
    xcrun simctl launch "$udid" "$app" "$@" >/dev/null
}

# App Store Connect refuses a PNG with an alpha channel, so each frame is saved as plain RGB (needs ffmpeg).
shot() {
    xcrun simctl io "$udid" screenshot "$out/$1-$kind.rgba.png" >/dev/null 2>&1
    ffmpeg -hide_banner -loglevel error -y -i "$out/$1-$kind.rgba.png" -pix_fmt rgb24 "$out/$1-$kind.png"
    rm "$out/$1-$kind.rgba.png"
    echo "$out/$1-$kind.png"
}

xr18=(-previewOutputs 18 -previewInterfaceName X18/XR18)
mixer=(-mixerAddress 192.168.1.20)
take2=(-previewTake "$take" -previewTakeNumber 2)

for mode in dark sunlight; do
    # Taken about 12 s in: the whole band, the vocal and the harmony are playing.
    launch yes "${take2[@]}" "${xr18[@]}" "${mixer[@]}" -previewAutoplay YES -appearanceMode $mode
    sleep 14; shot "$([ $mode = dark ] && echo 01 || echo 05)-playing-into-mixer-$mode"
    launch yes "${take2[@]}" "${xr18[@]}" "${mixer[@]}" -previewAutoplay YES -previewScreen takes -appearanceMode $mode
    sleep 14; shot "$([ $mode = dark ] && echo 02 || echo 06)-take-list-mini-player-$mode"
done

# 03: Song 2's Marker tapped, then about 10 s into the song. The chip's place on screen differs by device.
launch yes "${take2[@]}" "${xr18[@]}" "${mixer[@]}" -previewAutoplay YES -appearanceMode dark
sleep 3
if [ "$kind" = ipad ]; then "$idb" ui tap --udid "$udid" 390 1077; else "$idb" ui tap --udid "$udid" 356 643; fi
sleep 12; shot 03-jump-to-song-dark

# 04: the stereo preview on a phone's own speaker (2 outputs).
launch no "${take2[@]}" -previewOutputs 2 -previewInterfaceName Speaker -previewAutoplay YES -appearanceMode dark
sleep 14; shot 04-preview-on-speaker-dark

# 07: the Folder of Stems, as a DAW exported it.
launch yes -previewFolder "$stems" "${xr18[@]}" "${mixer[@]}" -previewAutoplay YES -appearanceMode dark
sleep 14; shot 07-folder-of-stems-dark

# 08: paused with a switch still pending: the Restore banner.
launch yes "${take2[@]}" "${xr18[@]}" "${mixer[@]}" -previewAutoplay YES -previewPauseAfter 9 -appearanceMode dark
sleep 12; shot 08-restore-banner-dark

# 09: no Mixer set up: the Mixer sheet's list of channels to set to USB by hand.
launch no "${take2[@]}" "${xr18[@]}" -previewAutoplay YES -previewSheet mixer -appearanceMode dark
sleep 14; shot 09-hand-set-list-dark

# 10: Play with a mixer set up asks to switch its channels to USB. It needs a mixer that answers: ShowRecorder's
# tools/mixer-sim (xr18-band.json) on this Mac, on 127.0.0.1. The chip shows 192.168.1.20, as in the other frames.
if python3 - <<'PY'
import socket, sys
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(1)
s.sendto(b"/xinfo\0\0,\0\0\0", ("127.0.0.1", 10024))
try: s.recvfrom(512)
except OSError: sys.exit(1)
PY
then
    launch no "${take2[@]}" "${xr18[@]}" -mixerAddress 127.0.0.1 -previewMixerLabel 192.168.1.20 -previewStartFlow YES \
        -previewAutoplay YES -appearanceMode dark
    sleep 7; shot 10-switch-to-usb-dark
else
    echo "Skipped 10-switch-to-usb-dark: no mixer answers on 127.0.0.1:10024 (start ShowRecorder's tools/mixer-sim)." >&2
fi

xcrun simctl terminate "$udid" "$app" 2>/dev/null || true
xcrun simctl spawn "$udid" defaults delete "$app" 2>/dev/null || true
