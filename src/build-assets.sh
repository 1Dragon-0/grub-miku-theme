#!/usr/bin/env bash
# Generate the PF2 fonts and 9-slice pixmaps used by the GRUB theme.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
OUT="$HERE/../Miku-HUD-1080p"
FONTS="${FONT_DIR:-$HOME/.local/share/fonts}"
REG="$FONTS/CaskaydiaCoveNerdFontMono-Regular.ttf"
BOLD="$FONTS/CaskaydiaCoveNerdFontMono-Bold.ttf"

die() { echo "ERROR: $*" >&2; exit 1; }
command -v grub-mkfont >/dev/null || die "grub-mkfont is required."
command -v magick >/dev/null || die "ImageMagick 7 (magick) is required."
[ -f "$REG" ] && [ -f "$BOLD" ] || die "Caskaydia Cove Nerd Font Mono not found in $FONTS (set FONT_DIR=...)"
mkdir -p "$OUT"

TEAL="rgba(57,197,187,0.95)"
TEAL_SOFT="rgba(155,243,236,0.95)"
MAGENTA="rgba(255,61,174,0.95)"

# --- fonts ----------------------------------------------------------------
# Latin range plus accents, for boot entries in Latin languages
grub-mkfont -s 19 -r 32-383 -n "Miku Term" -o "$OUT/miku-regular-19.pf2" "$REG"
grub-mkfont -s 19 -r 32-383 -b -n "Miku Term" -o "$OUT/miku-bold-19.pf2" "$BOLD"
grub-mkfont -s 14 -r 32-383 -n "Miku Term" -o "$OUT/miku-regular-14.pf2" "$REG"

# --- selected row (52 px tall) -------------------------------------------
# w: magenta accent + teal fill
magick -size 12x52 xc:none \
  -fill "rgba(57,197,187,0.20)" -draw "rectangle 0,0 11,51" \
  -fill "$MAGENTA" -draw "rectangle 0,0 2,51" \
  -fill "rgba(155,243,236,0.55)" -draw "rectangle 3,0 11,0" \
  -fill "rgba(155,243,236,0.28)" -draw "rectangle 3,51 11,51" \
  PNG32:"$OUT/select_w.png"
# c: fill + top/bottom borders
magick -size 8x52 xc:none \
  -fill "rgba(57,197,187,0.18)" -draw "rectangle 0,0 7,51" \
  -fill "rgba(155,243,236,0.55)" -draw "rectangle 0,0 7,0" \
  -fill "rgba(155,243,236,0.28)" -draw "rectangle 0,51 7,51" \
  PNG32:"$OUT/select_c.png"
# e: fill + right border
magick -size 12x52 xc:none \
  -fill "rgba(57,197,187,0.16)" -draw "rectangle 0,0 11,51" \
  -fill "rgba(155,243,236,0.55)" -draw "rectangle 0,0 11,0" \
  -fill "rgba(155,243,236,0.28)" -draw "rectangle 0,51 11,51" \
  -fill "rgba(57,197,187,0.55)" -draw "rectangle 11,1 11,50" \
  PNG32:"$OUT/select_e.png"

# --- timeout bar (12 px tall) --------------------------------------------
# track
magick -size 8x12 xc:none \
  -fill "rgba(3,12,22,0.55)" -draw "rectangle 0,0 7,11" \
  -fill "rgba(57,197,187,0.35)" -draw "rectangle 0,0 7,0" \
  -fill "rgba(57,197,187,0.20)" -draw "rectangle 0,11 7,11" \
  PNG32:"$OUT/progress_frame_c.png"
magick -size 6x12 xc:none \
  -fill "rgba(3,12,22,0.55)" -draw "rectangle 0,0 5,11" \
  -fill "rgba(57,197,187,0.45)" -draw "rectangle 0,0 5,0" \
  -fill "rgba(57,197,187,0.25)" -draw "rectangle 0,11 5,11" \
  -fill "rgba(57,197,187,0.45)" -draw "rectangle 0,0 0,11" \
  PNG32:"$OUT/progress_frame_w.png"
magick -size 6x12 xc:none \
  -fill "rgba(3,12,22,0.55)" -draw "rectangle 0,0 5,11" \
  -fill "rgba(57,197,187,0.45)" -draw "rectangle 0,0 5,0" \
  -fill "rgba(57,197,187,0.25)" -draw "rectangle 0,11 5,11" \
  -fill "rgba(57,197,187,0.45)" -draw "rectangle 5,0 5,11" \
  PNG32:"$OUT/progress_frame_e.png"
# teal fill
magick -size 8x12 xc:none \
  -fill "$TEAL" -draw "rectangle 0,0 7,11" \
  -fill "$TEAL_SOFT" -draw "rectangle 0,0 7,2" \
  PNG32:"$OUT/progress_hl_c.png"
magick -size 6x12 xc:none \
  -fill "$TEAL" -draw "rectangle 0,0 5,11" \
  -fill "$TEAL_SOFT" -draw "rectangle 0,0 5,2" \
  PNG32:"$OUT/progress_hl_w.png"
magick -size 6x12 xc:none \
  -fill "$TEAL" -draw "rectangle 0,0 5,11" \
  -fill "$TEAL_SOFT" -draw "rectangle 0,0 5,2" \
  PNG32:"$OUT/progress_hl_e.png"

# --- scrollbar ------------------------------------------------------------
magick -size 4x8 xc:none -fill "rgba(57,197,187,0.10)" -draw "rectangle 0,0 3,7" \
  PNG32:"$OUT/sb_frame_c.png"
magick -size 6x10 xc:none -fill "rgba(57,197,187,0.75)" -draw "rectangle 0,0 5,9" \
  PNG32:"$OUT/sb_thumb_n.png"
magick -size 6x10 xc:none -fill "rgba(57,197,187,0.75)" -draw "rectangle 0,0 5,9" \
  PNG32:"$OUT/sb_thumb_c.png"
magick -size 6x10 xc:none -fill "rgba(57,197,187,0.75)" -draw "rectangle 0,0 5,9" \
  PNG32:"$OUT/sb_thumb_s.png"

# --- GRUB console box (9-slice) ------------------------------------------
magick -size 18x18 xc:none -fill "rgba(3,10,18,0.88)" -stroke "rgba(57,197,187,0.85)" \
  -strokewidth 1 -draw "rectangle 0,0 17,17" PNG32:"$OUT/terminal_box_c.png"
for g in n s e w; do
  case $g in
    n|s) magick -size 8x18 xc:none -fill "rgba(3,10,18,0.88)" -stroke "rgba(57,197,187,0.85)" \
           -strokewidth 1 -draw "rectangle 0,0 7,17" PNG32:"$OUT/terminal_box_$g.png" ;;
    e|w) magick -size 18x8 xc:none -fill "rgba(3,10,18,0.88)" -stroke "rgba(57,197,187,0.85)" \
           -strokewidth 1 -draw "rectangle 0,0 17,7" PNG32:"$OUT/terminal_box_$g.png" ;;
  esac
done
for c in nw ne sw se; do
  magick -size 18x18 xc:none -fill "rgba(3,10,18,0.88)" -stroke "rgba(57,197,187,0.85)" \
    -strokewidth 1 -draw "rectangle 0,0 17,17" PNG32:"$OUT/terminal_box_$c.png"
done

echo "OK -> $OUT"
ls -la "$OUT"/*.pf2
