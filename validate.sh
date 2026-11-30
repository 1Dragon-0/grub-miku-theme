#!/usr/bin/env bash
# Static validator for the theme. Does not require root.
set -euo pipefail
cd "$(dirname "$0")"
T="${1:-Miku-HUD-1080p}"
fail=0
ok()   { printf "  [ok]   %s\n" "$1"; }
bad()  { printf "  [FAIL] %s\n" "$1"; fail=1; }

echo "== Validating $T =="
[ -f "$T/theme.txt" ] && ok "theme.txt present" || bad "theme.txt missing"
[ -f "$T/background.png" ] && ok "background.png present" || bad "background.png missing"

# 1) images: format and size
while IFS= read -r -d '' png; do
  magick identify "$png" >/dev/null 2>&1 || bad "unreadable PNG: $png"
done < <(find "$T" -maxdepth 1 -name '*.png' -print0)
bg_dims=$(magick identify -format "%wx%h" "$T/background.png" 2>/dev/null || true)
[ "$bg_dims" = "1920x1080" ] && ok "background is 1920x1080" || bad "unexpected background size: ${bg_dims:-?}"

# 2) PF2 fonts: internal names referenced by the theme
for f in "Miku Term Regular 19" "Miku Term Bold 19" "Miku Term Regular 14"; do
  if grep -q "$f" <(strings "$T"/miku-*.pf2 2>/dev/null); then
    ok "embedded font: $f"
  else
    bad "font not found: $f"
  fi
done

# 3) styles referenced in theme.txt -> existing files
missing=$(
python3 - "$T" <<'PY'
import glob, os, re, sys
t = sys.argv[1]
txt = open(os.path.join(t, "theme.txt"), encoding="utf-8").read()
bad = [s for s in re.findall(r'"([^"]*_[^"]*\.png)"', txt)
       if not glob.glob(os.path.join(t, s))]
print("\n".join(bad))
PY
)
if [ -z "$missing" ]; then
  ok "all *_*.png styles referenced by theme.txt exist"
else
  bad "styles with no matching file: $missing"
fi

# 4) valid GRUB 2.12 properties + quoted numeric globals
prop_err=$(
python3 - "$T/theme.txt" <<'PY'
import re, sys

COMMON = {"left", "top", "width", "height", "visible", "id"}
ALLOWED = {
    "label": COMMON | {"text", "font", "color", "align"},
    "image": COMMON | {"file"},
    "progress_bar": COMMON | {
        "fg_color", "bg_color", "border_color", "text_color",
        "bar_style", "highlight_style", "highlight_overlay", "font", "text"},
    "boot_menu": COMMON | {
        "item_font", "selected_item_font", "item_color", "selected_item_color",
        "icon_width", "icon_height", "item_height", "item_padding",
        "item_icon_space", "item_spacing", "menu_pixmap_style",
        "item_pixmap_style", "selected_item_pixmap_style", "scrollbar",
        "scrollbar_frame", "scrollbar_thumb", "scrollbar_width",
        "scrollbar_left_pad", "scrollbar_right_pad", "scrollbar_top_pad",
        "scrollbar_bottom_pad", "scrollbar_thumb_overlay", "scrollbar_slice"},
    "circular_progress": COMMON | {
        "center_bitmap", "tick_bitmap", "num_ticks", "ticks_disappear",
        "start_angle"},
}
GLOBALS = {
    "title-text", "title-font", "title-color", "message-font",
    "message-color", "message-bg-color", "desktop-image",
    "desktop-image-scale-method", "desktop-image-h-align",
    "desktop-image-v-align", "desktop-color", "terminal-box",
    "terminal-border", "terminal-left", "terminal-top", "terminal-width",
    "terminal-height", "terminal-font",
}
errors = []
ctx = None
for n, raw in enumerate(open(sys.argv[1], encoding="utf-8"), 1):
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    m = re.match(r"^\+\s*([a-z_]+)\s*\{$", line)
    if m:
        ctx = m.group(1)
        if ctx not in ALLOWED:
            errors.append(f"{n}: unknown component {ctx}")
        continue
    if line == "}":
        ctx = None
        continue
    if ctx is None:
        m = re.match(r"^([A-Za-z0-9_-]+)\s*:\s*(.+)$", line)
        if not m:
            errors.append(f"{n}: invalid global statement")
            continue
        name, value = m.groups()
        if name not in GLOBALS:
            errors.append(f"{n}: unknown global property '{name}'")
        if name in {"terminal-left", "terminal-top", "terminal-width",
                    "terminal-height", "terminal-border"}:
            if not re.fullmatch(r'"[0-9]+"', value.strip()):
                errors.append(
                    f'{n}: \'{name}\' must be a quoted integer, e.g. "{name}: \\"154\\""')
        elif not (re.fullmatch(r'"[^"]*"', value.strip())
                  or re.fullmatch(r"#[0-9A-Fa-f]{3,8}", value.strip())):
            errors.append(
                f"{n}: unquoted global value (GRUB rejects it): {name}: {value}")
        continue
    m = re.match(r"^([a-z0-9_-]+)\s*=\s*(.+)$", line)
    if not m:
        errors.append(f"{n}: invalid property in {ctx}")
        continue
    name = m.group(1)
    if name not in ALLOWED[ctx]:
        errors.append(f"{n}: unknown property '{name}' in {ctx}")
print("\n".join(errors))
PY
)
if [ -z "$prop_err" ]; then
  ok "properties and values are GRUB 2.12 compatible"
else
  while IFS= read -r e; do bad "$e"; done <<< "$prop_err"
fi

# 5) structural risks
if grep -qE '^\s*(left|top|width|height)\s*=\s*-' "$T/theme.txt"; then
  bad "negative geometry in theme.txt"
else
  ok "no negative geometry"
fi
if grep -qE 'desktop-image|background' "$T/theme.txt"; then ok "background linked"; else bad "background not linked"; fi
if grep -q 'fonts/' "$T/theme.txt"; then bad "theme.txt references a fonts/ subdirectory (GRUB does not load it)"; fi

if [ "$fail" -ne 0 ]; then
  echo "== VALIDATION FAILED: do not install =="
  exit 1
fi
echo "== Validation passed =="
