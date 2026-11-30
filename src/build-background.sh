#!/usr/bin/env bash
# Render the 1920x1080 HUD background used by the GRUB theme.
# Usage: ./build-background.sh [wallpaper.jpg]
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
OUT="$HERE/../Miku-HUD-1080p"
BUILD="${BUILD_DIR:-$HERE/.build}"
FONTS="${FONT_DIR:-$HOME/.local/share/fonts}"
SRC_IMG="${1:-${MIKU_WALLPAPER:-$HOME/Imágenes/fondos/miku-grub.jpg}}"
BOLD="$FONTS/CaskaydiaCoveNerdFontMono-Bold.ttf"
REG="$FONTS/CaskaydiaCoveNerdFontMono-Regular.ttf"

die() { echo "ERROR: $*" >&2; exit 1; }
command -v magick >/dev/null || die "ImageMagick 7 (magick) is required."
[ -f "$SRC_IMG" ] || die "wallpaper not found: $SRC_IMG (pass it as the first argument)"
[ -f "$BOLD" ] && [ -f "$REG" ] || die "Caskaydia Cove Nerd Font Mono not found in $FONTS (set FONT_DIR=...)"

TEAL="#39C5BB"
TEAL_SOFT="#7FF0E7"
MAGENTA="#FF3DAE"
DIM="#7C93A8"
INK="#02060F"
WHITE="#EAFBFF"

mkdir -p "$BUILD" "$OUT"
cd "$BUILD"

magick "$SRC_IMG" -resize 1920x1080^ -gravity north -extent 1920x1080 base.png

# --- readability layers ---------------------------------------------------
# horizontal gradient: darkens the left side behind the menu
magick -size 1920x1 gradient:"rgba(2,6,15,0.90)-rgba(2,6,15,0)" \
       -resize 1920x1080\! left-fade.png
# top gradient: keeps the HUD and title legible
magick -size 1x1080 gradient:"rgba(2,6,15,0.62)-rgba(2,6,15,0)" \
       -resize 1920x1080\! top-fade.png
# subtle scanlines (tile keeps its alpha channel)
magick -size 1x4 xc:none -fill "rgba(0,0,0,0.12)" -draw "rectangle 0,0 0,0" \
       PNG32:scan-tile.png
magick -size 1920x1080 tile:scan-tile.png scan.png

magick base.png left-fade.png -compose over -composite \
       top-fade.png -compose over -composite \
       scan.png  -compose over -composite bg.png

# --- HUD chrome -----------------------------------------------------------
draw_text() { # x y gravity fontsize font kerning color text
  magick bg.png -font "$5" -pointsize "$4" -kerning "$6" -fill "$7" \
         -gravity "$3" -annotate "+$1+$2" "$8" bg.png
}

G=NorthWest

# frame corners
magick bg.png -fill none -stroke "rgba(57,197,187,0.45)" -strokewidth 2 \
  -draw "path 'M 40,104 L 40,40 L 104,40'" \
  -draw "path 'M 1816,40 L 1880,40 L 1880,104'" \
  -draw "path 'M 40,976 L 40,1040 L 104,1040'" \
  -draw "path 'M 1816,1040 L 1880,1040 L 1880,976'" bg.png

# top-left node status
draw_text 76 58 "$G" 14 "$REG" 2 "rgba(127,240,231,0.80)" "NODE://MIKU-01"
draw_text 76 80 "$G" 11 "$REG" 2 "rgba(124,147,168,0.65)" "39 // AUDIO LINK ESTABLISHED"

# top-right status + signal bars
draw_text 76 60 NorthEast 14 "$REG" 2 "rgba(127,240,231,0.80)" "LINK ACTIVE"
for i in 0 1 2 3; do
  h=$((6 + i * 6)); x=$((1600 + i * 12)); y=$((78 - h))
  magick bg.png -fill "rgba(57,197,187,0.85)" -draw "rectangle $x,$y $((x+6)),78" bg.png
done

# --- title ----------------------------------------------------------------
# teal glow on a transparent layer so the wallpaper stays sharp
magick -size 1920x1080 xc:none -font "$BOLD" -pointsize 76 -kerning 1 \
  -fill "rgba(57,197,187,0.80)" -gravity "$G" \
  -annotate "+211+92" "MIKU START" -annotate "+112+92" "//" \
  -blur 0x9 titorglow.png
magick bg.png titorglow.png -compose over -composite bg.png
# offset magenta shadow
magick -size 1920x1080 xc:none -font "$BOLD" -pointsize 76 -kerning 1 \
  -fill "rgba(255,61,174,0.55)" -gravity "$G" \
  -annotate "+214+95" "MIKU START" -annotate "+115+95" "//" \
  -blur 0x2 titormag.png
magick bg.png titormag.png -compose over -composite bg.png
# sharp text: "//" magenta, rest white
draw_text 112 92 "$G" 76 "$BOLD" 1 "$MAGENTA" "//"
draw_text 211 92 "$G" 76 "$BOLD" 1 "$WHITE" "MIKU START"
draw_text 112 196 "$G" 20 "$REG" 7 "$TEAL_SOFT" "[ THE WORLD IS MINE ]"

# divider line with central diamond
magick bg.png -fill "rgba(57,197,187,0.50)" -draw "rectangle 110,240 940,241" \
  -fill "$MAGENTA" -stroke "rgba(255,61,174,0.35)" -strokewidth 4 \
  -draw "polygon 525,234 531,240 525,246 519,240" bg.png

# --- menu panel -----------------------------------------------------------
magick bg.png -fill "rgba(4,13,24,0.76)" -stroke "rgba(57,197,187,0.55)" -strokewidth 1.6 \
  -draw "path 'M 110,366 L 126,350 L 944,350 L 960,366 L 960,774 L 944,790 L 126,790 L 110,774 Z'" \
  -fill none -stroke "$MAGENTA" -strokewidth 3 \
  -draw "path 'M 942,350 L 960,350 L 960,368'" \
  -draw "path 'M 128,790 L 110,790 L 110,772'" bg.png

# faint inner band at the top of the panel
magick bg.png -fill "rgba(57,197,187,0.10)" -draw "rectangle 126,366 944,394" bg.png

draw_text 142 368 "$G" 15 "$BOLD" 3 "rgba(214,247,248,0.95)" "SELECT BOOT TARGET"
draw_text 976 371 NorthEast 12 "$REG" 2 "rgba(124,147,168,0.85)" "AUTH: MIKU"
magick bg.png -fill "rgba(57,197,187,0.25)" -draw "rectangle 126,404 944,405" bg.png

# panel footer
magick bg.png -fill "rgba(57,197,187,0.20)" -draw "rectangle 126,752 944,753" bg.png
draw_text 142 760 "$G" 12 "$REG" 2 "rgba(124,147,168,0.90)" "STATUS: STANDBY"
draw_text 976 760 NorthEast 12 "$REG" 2 "rgba(124,147,168,0.90)" "ENC: VOCALOID-39"

# --- timeout bar: baked track --------------------------------------------
magick bg.png -fill "rgba(57,197,187,0.12)" -stroke "rgba(57,197,187,0.35)" -strokewidth 1 \
  -draw "rectangle 110,816 630,828" bg.png

# --- key hints / footer ---------------------------------------------------
draw_text 76 995 "$G" 13 "$REG" 2 "rgba(150,175,190,0.88)" \
  "[↑/↓] SELECT      [ENTER] EXECUTE      [E] EDIT      [C] CONSOLE"
draw_text 76 1026 "$G" 11 "$REG" 2 "rgba(124,147,168,0.60)" "/illust // nik ibi"
draw_text 76 1020 NorthEast 11 "$REG" 2 "rgba(57,197,187,0.70)" "VOCALOID // 39 // LINK STABLE"

magick bg.png -depth 8 PNG32:"$OUT/background.png"
magick identify "$OUT/background.png"
