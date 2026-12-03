#!/bin/sh
# The home page hero's device pair, made from the app's raw App Store frames (docs/app-store/screenshots), which show
# only the fixture Show "Saturday Show". Never point this at the Cambridge-MT test Stems or a frame with debug text.
#
# Sized for a 2x screen at the largest width the hero shows them (about 430 px for the iPad, 150 px for the iPhone),
# like showrecorder.app's hero files (ipad-01-recording.jpg is 900 x 1200). Run from the repo root or website/:
#
#   sh website/scripts/hero-images.sh
set -eu
cd "$(dirname "$0")/../.."
src=docs/app-store/screenshots
out=website/public/images

# iPad: frame 3, "Jump straight to the song" (frame 1's meters are being retaken with calmer levels).
magick "$src/ipad-13/03-jump-to-song-dark.png" -resize 900x1200 -strip -interlace JPEG -sampling-factor 4:4:4 \
  -quality 78 "$out/ipad-jump-to-song-dark.jpg"
# iPhone: frame 2, the Take list with the mini player.
magick "$src/iphone-6.9/02-take-list-mini-player-dark.png" -resize 400x -strip -interlace JPEG -sampling-factor 4:4:4 \
  -quality 78 "$out/iphone-take-list-dark.jpg"

magick identify -format '%f %wx%h %b\n' "$out/ipad-jump-to-song-dark.jpg" "$out/iphone-take-list-dark.jpg"
