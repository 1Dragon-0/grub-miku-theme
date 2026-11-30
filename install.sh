#!/usr/bin/env bash
# Install the Miku HUD GRUB theme with pre-flight validation and automatic rollback.
# Usage: sudo ./install.sh
set -Eeuo pipefail

BASE=$(cd "$(dirname "$0")" && pwd)
SRC="$BASE/Miku-HUD-1080p"
DEST=/boot/grub/themes/Miku-HUD-1080p
DEF=/etc/default/grub
CFG=/boot/grub/grub.cfg
TS=$(date +%Y%m%d-%H%M%S)
BK="/var/backups/grub-miku-$TS"
LATEST=/var/backups/grub-miku-LATEST
ORIGINAL=/var/backups/grub-miku-ORIGINAL

[ "$EUID" -eq 0 ] || { echo "ERROR: run this script with sudo." >&2; exit 1; }

say() { printf "\n\033[1;36m== %s ==\033[0m\n" "$*"; }
die() { printf "\n\033[1;31mERROR: %s\033[0m\n" "$*" >&2; exit 1; }

say "1/6 Static theme validation"
"$BASE/validate.sh" "$SRC" || die "validation failed; boot configuration was not touched."

say "2/6 Space and system checks"
avail=$(df --output=avail -k /boot | tail -1 | tr -d ' ')
[ "$avail" -ge 40960 ] || die "not enough free space on /boot (${avail} KiB available)."
[ -f "$DEF" ] || die "$DEF not found"
[ -f "$CFG" ] || die "$CFG not found"
echo "Free space on /boot: ${avail} KiB"

say "3/6 Backup"
# Keep the first backup WITHOUT the Miku theme as the real restore point.
if [ ! -f "$ORIGINAL" ] && [ -f "$LATEST" ]; then
  prev=$(cat "$LATEST" 2>/dev/null || true)
  if [ -f "$prev/default-grub" ] && ! grep -q "Miku-HUD-1080p" "$prev/default-grub"; then
    printf '%s\n' "$prev" > "$ORIGINAL"
    echo "Original restore point kept: $prev"
  fi
fi
install -d -m 700 "$BK"
cp -a "$DEF" "$BK/default-grub"
cp -a "$CFG" "$BK/grub.cfg"
HAD_THEME=0
if [ -d "$DEST" ]; then
  HAD_THEME=1
  tar czf "$BK/previous-theme.tar.gz" -C "$(dirname "$DEST")" "$(basename "$DEST")"
  echo "Previous theme archived at $BK/previous-theme.tar.gz"
fi
printf '%s\n' "$BK" > "$LATEST"
if [ ! -f "$ORIGINAL" ] && ! grep -q "Miku-HUD-1080p" "$BK/default-grub"; then
  printf '%s\n' "$BK" > "$ORIGINAL"
fi
echo "Backup: $BK"

rollback() {
  set +e
  echo "Restoring the previous /etc/default/grub and grub.cfg..."
  cp -a "$BK/default-grub" "$DEF"
  cp -a "$BK/grub.cfg" "$CFG"
  rm -rf "$DEST"
  if [ "$HAD_THEME" = 1 ] && [ -f "$BK/previous-theme.tar.gz" ]; then
    tar xzf "$BK/previous-theme.tar.gz" -C "$(dirname "$DEST")"
  fi
  /usr/sbin/update-grub >/dev/null 2>&1
  echo "Rollback complete. The boot configuration is back to its previous state."
  echo "Backup kept at: $BK"
  exit 1
}
trap rollback ERR

say "4/6 Copying the theme to /boot/grub/themes"
TMP="$DEST.new.$$"
rm -rf "$TMP"
cp -a "$SRC" "$TMP"
chown -R root:root "$TMP"
find "$TMP" -type d -exec chmod 755 {} +
find "$TMP" -type f -exec chmod 644 {} +
rm -rf "$DEST"
mv "$TMP" "$DEST"
echo "Installed at $DEST"

say "5/6 Configuring GRUB"
python3 - "$DEF" "$DEST" <<'PY' || rollback
import re, sys
p, dest = sys.argv[1], sys.argv[2]
managed = {
    "GRUB_THEME": f'"{dest}/theme.txt"',
    "GRUB_FONT": f'"{dest}/miku-regular-19.pf2"',
    "GRUB_GFXMODE": '"1920x1080,auto"',
    "GRUB_GFXPAYLOAD_LINUX": "keep",
    "GRUB_TERMINAL_OUTPUT": '"gfxterm"',
    "GRUB_TIMEOUT_STYLE": "menu",
}
lines = open(p, encoding="utf-8").read().splitlines()
seen, out = set(), []
for line in lines:
    m = re.match(r"\s*([A-Z0-9_]+)\s*=", line)
    if m and m.group(1) in managed:
        k = m.group(1)
        if k in seen:
            continue
        out.append(f"{k}={managed[k]}")
        seen.add(k)
    else:
        out.append(line)
missing = [k for k in managed if k not in seen]
if missing:
    out += ["", "# --- Miku HUD theme (managed by grub-miku-theme) ---"]
    out += [f"{k}={managed[k]}" for k in missing]
open(p + ".new", "w", encoding="utf-8").write("\n".join(out) + "\n")
PY
mv "$DEF.new" "$DEF"
grep -E '^(GRUB_THEME|GRUB_FONT|GRUB_GFXMODE|GRUB_TIMEOUT_STYLE)=' "$DEF"

say "6/6 Regenerating and verifying grub.cfg"
if ! /usr/sbin/update-grub; then rollback; fi
[ -s "$CFG" ] || rollback
if ! grub-script-check "$CFG"; then rollback; fi
grep -q "Miku-HUD-1080p/theme.txt" "$CFG" || die "grub.cfg does not reference the theme (run restore-default.sh)."
grep -q "loadfont .*miku-" "$CFG" || die "grub.cfg does not load the theme fonts (run restore-default.sh)."
[ "$(grep -cE '^[[:space:]]*menuentry' "$CFG")" -ge 1 ] || die "grub.cfg has no boot entries (run restore-default.sh)."
[ -r "$DEST/background.png" ] || die "background is not readable by GRUB (run restore-default.sh)."
sync

say "DONE"
cat <<EOF
Active theme: Miku HUD 1080p
  - theme:     $DEST/theme.txt
  - backup:    $BK
  - restore:   sudo $BASE/restore-default.sh

Safety net:
  * GRUB only loads the theme when theme.txt exists and is readable; if it is
    missing, GRUB falls back to its default menu automatically.
  * grub.cfg was validated with grub-script-check and has boot entries.
  * The menu stays visible (GRUB_TIMEOUT_STYLE=menu) for easy recovery.
Reboot to see it. To undo: sudo $BASE/restore-default.sh
EOF
