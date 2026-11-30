#!/usr/bin/env bash
# Restore the GRUB configuration used before the Miku theme.
# Usage: sudo ./restore-default.sh [backup-directory]
set -Eeuo pipefail

DEF=/etc/default/grub
CFG=/boot/grub/grub.cfg
LATEST=/var/backups/grub-miku-LATEST
ORIGINAL=/var/backups/grub-miku-ORIGINAL

if [ -n "${1:-}" ]; then
  BK="$1"
elif [ -f "$ORIGINAL" ]; then
  BK=$(cat "$ORIGINAL")
else
  BK=$(cat "$LATEST" 2>/dev/null || true)
fi

[ "$EUID" -eq 0 ] || { echo "ERROR: run this script with sudo." >&2; exit 1; }
[ -n "${BK:-}" ] && [ -d "$BK" ] || { echo "ERROR: no valid backup found." >&2; exit 1; }
[ -f "$BK/default-grub" ] || { echo "ERROR: missing $BK/default-grub" >&2; exit 1; }

echo "Restoring from $BK"
cp -a "$BK/default-grub" "$DEF"
if [ -f "$BK/grub.cfg" ]; then
  cp -a "$BK/grub.cfg" "$CFG"
fi
/usr/sbin/update-grub
grub-script-check "$CFG"
echo "Done: the previous configuration has been restored."
