#!/usr/bin/env bash
# Approximate GRUB render for design iteration (not a real GRUB screenshot).
# Output: src/.build/preview-mock.png
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
T="$HERE/../Miku-HUD-1080p"
BUILD="${BUILD_DIR:-$HERE/.build}"
FONTS="${FONT_DIR:-$HOME/.local/share/fonts}"
REG="$FONTS/CaskaydiaCoveNerdFontMono-Regular.ttf"
BOLD="$FONTS/CaskaydiaCoveNerdFontMono-Bold.ttf"
OUT="$BUILD/preview-mock.png"

command -v magick >/dev/null || { echo "ERROR: ImageMagick 7 (magick) is required." >&2; exit 1; }
[ -f "$REG" ] && [ -f "$BOLD" ] || { echo "ERROR: Caskaydia Cove Nerd Font Mono not found in $FONTS (set FONT_DIR=...)" >&2; exit 1; }
mkdir -p "$BUILD"
cd "$BUILD"

# selected row: 818x52
magick -size 818x52 xc:none \
  "$T/select_w.png" -geometry +0+0 -composite \
  \( "$T/select_c.png" -resize 794x52\! \) -geometry +12+0 -composite \
  "$T/select_e.png" -geometry +806+0 -composite row.png

cp "$T/background.png" "$OUT"

# timeout bar (track + 62% fill)
magick -size 520x12 xc:none \
  "$T/progress_frame_w.png" -geometry +0+0 -composite \
  \( "$T/progress_frame_c.png" -resize 508x12\! \) -geometry +6+0 -composite \
  "$T/progress_frame_e.png" -geometry +514+0 -composite frame.png
magick "$OUT" frame.png -geometry +110+816 -composite "$OUT"

magick -size 322x12 xc:none \
  "$T/progress_hl_w.png" -geometry +0+0 -composite \
  \( "$T/progress_hl_c.png" -resize 310x12\! \) -geometry +6+0 -composite \
  "$T/progress_hl_e.png" -geometry +316+0 -composite hl.png
magick "$OUT" hl.png -geometry +110+816 -composite "$OUT"

# selected row + sample entries
magick "$OUT" row.png -geometry +126+416 -composite "$OUT"

magick "$OUT" -font "$BOLD" -pointsize 19 -fill "#EAFBFF" -gravity NorthWest \
  -annotate +142+428 "Debian GNU/Linux" \
  -font "$REG" -fill "#A8BFD0" \
  -annotate +142+486 "Advanced options for Debian GNU/Linux" \
  -annotate +142+544 "Debian GNU/Linux, with Linux 6.12.118-amd64 (recovery mode)" \
  -annotate +142+602 "UEFI Firmware Settings" \
  -annotate +142+660 "Memory test (memtest86+)" \
  -font "$REG" -pointsize 14 -fill "#39C5BB" \
  -gravity NorthWest -annotate +110+843 "AUTO-EXEC IN 5 SEC :: PRESS ANY KEY TO ABORT" \
  "$OUT"

magick identify "$OUT"
