#!/bin/sh
# The share image for pasted links (Open Graph and Twitter card): scripts/og-image/template.html, screenshotted by
# headless Chromium at 1200 x 630, then stripped and recompressed by ImageMagick. Run from the repo root or website/:
#
#   sh website/scripts/og-image.sh
#
# Facebook caches an image by its URL: when the image changes, give it a new file name (OUT below) and point
# OG_IMAGE.url in lib/metadata.ts at it. Needs chromium (or set CHROMIUM) and magick, and the Liberation Sans font.
set -eu
cd "$(dirname "$0")/.."
OUT=public/og-image-vsc.png
chrome=${CHROMIUM:-$(command -v chromium || command -v chromium-browser || command -v google-chrome)}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

"$chrome" --headless --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --window-size=1200,630 \
  --allow-file-access-from-files --user-data-dir="$tmp/profile" --screenshot="$tmp/shot.png" \
  "file://$PWD/scripts/og-image/template.html" >/dev/null 2>&1

magick "$tmp/shot.png" -crop 1200x630+0+0 +repage -strip -define png:compression-filter=1 -define png:compression-level=9 "$OUT"
magick identify -format '%f %wx%h %b\n' "$OUT"
