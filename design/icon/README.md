# The app icon

ShowRecorder's seven Stem bars (the same colors, order, sizes and spacing, measured from its 1024 icon) over a glowing
green play triangle, on its dark gradient: the sibling of ShowRecorder's red record ring. Chosen by Eric on
2026-12-02 as option 4 of `compare.png`, for now.

- `icon-ios.svg`: the iOS icon (1024, full bleed; the PNG is flattened, no alpha).
- `icon-mac.svg`: the Mac icon on the rounded-square grid (an 824 body in 1024).
- `backup-bars-inside/`: the kept alternative, smaller bars inside the triangle (option 2).

Render the app's PNGs from this folder with:

```bash
set=../../App/Assets.xcassets/AppIcon.appiconset
rsvg-convert -w 1024 -h 1024 icon-ios.svg | magick - -background "#1C1C22" -alpha remove -alpha off "$set/icon-ios-1024.png"
for s in 16 32 128 256 512; do
  rsvg-convert -w $s -h $s icon-mac.svg -o "$set/icon-mac-$s.png"
  rsvg-convert -w $((s*2)) -h $((s*2)) icon-mac.svg -o "$set/icon-mac-$s@2x.png"
done
```
