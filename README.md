# // MIKU START — Hatsune Miku GRUB Theme

A cyberpunk HUD boot menu for **GRUB 2**, themed after Hatsune Miku.
1920×1080, UEFI‑tested, with a live countdown bar, a neon teal/magenta palette
and an installer that validates the theme first and **rolls back automatically**
if anything fails.

![The theme running on GRUB 2.12 at 1920×1080](preview.png)

> **Artwork notice:** the background is third‑party fan art of Hatsune Miku by
> **nik ibi**. It is **not** covered by this project's MIT license and remains
> the property of its author. Read [NOTICE.md](NOTICE.md) before redistributing.

## Features

- Full‑screen 1920×1080 HUD: baked title, panel, frames, scanlines and readouts.
- Native GRUB boot menu with teal selection row, magenta accent and embedded font.
- Timeout progress bar and `AUTO-EXEC IN %d SEC` countdown using GRUB's own timer.
- Styled GRUB console (press `C`) with matching 9‑slice frame.
- No `grub-install`: only runtime configuration is touched (ESP, firmware and
  Secure Boot state are left alone).
- Static validator plus automatic backup/rollback around `update-grub`.
- Safe fallback: if `theme.txt` is missing or unreadable, GRUB simply draws its
  default menu.

## Requirements

- Linux with **GRUB 2** and `gfxterm` (tested with GRUB `2.12-9+deb13u4` on Debian 13).
- A **1920×1080** display mode. Geometry is absolute, so other 16:9 modes will
  render but the panel alignment will drift. See [Customization](#customization).
- `bash`, `python3` and root privileges for installation.
- For rebuilding assets only: ImageMagick 7 (`magick`), `grub-mkfont` and
  [Caskaydia Cove Nerd Font Mono](https://github.com/ryanoasis/nerd-fonts).

## Installation

```bash
git clone <repository-url> grub-miku-theme
cd grub-miku-theme
./validate.sh          # static checks, no root needed
sudo ./install.sh      # backup + install + verified grub.cfg
sudo reboot
```

The installer:

1. validates every image, PF2 font, style reference and theme property;
2. checks free space on `/boot` and backs up `/etc/default/grub`,
   `/boot/grub/grub.cfg` and the previously installed theme;
3. copies the theme to `/boot/grub/themes/Miku-HUD-1080p`;
4. sets `GRUB_THEME`, `GRUB_FONT`, `GRUB_GFXMODE="1920x1080,auto"`,
   `GRUB_TERMINAL_OUTPUT="gfxterm"` and `GRUB_TIMEOUT_STYLE=menu`;
5. regenerates `grub.cfg` and checks it with `grub-script-check`;
6. restores the previous configuration automatically if any step fails.

Backups live in `/var/backups/grub-miku-<timestamp>/`.
`/var/backups/grub-miku-ORIGINAL` always points to the first pre‑theme backup,
even after reinstalling.

## Uninstall / restore

```bash
sudo ./restore-default.sh            # restores the pre-Miku configuration
sudo ./restore-default.sh /var/backups/grub-miku-YYYYMMDD-HHMMSS
```

`restore-default.sh` restores `/etc/default/grub` and the backed‑up `grub.cfg`,
then runs `update-grub` again.

## Troubleshooting

- **`error: ... theme.txt:LINE:COLUMN property value invalid`** — GRUB points at
  the exact value it cannot parse. Global properties must be quoted strings:
  `terminal-left: "154"`, not `terminal-left: 154` or `"8%"`. Run `./validate.sh`;
  it checks property names, types and quoting against GRUB 2.12.
- **The theme does not appear** — GRUB falls back to its default menu. Confirm
  that `GRUB_THEME` points to an existing, readable `theme.txt`.
- **Emergency shell** — at the GRUB menu press `c` for the command line, or `e`
  to edit the selected entry. Recovery entries are left untouched.

## Customization

Everything visual is defined in `Miku-HUD-1080p/theme.txt` and `background.png`.
The title, panel and HUD readouts are **baked into the background**; the boot
entries, selection row, scrollbar and countdown are drawn by GRUB at runtime.

- **Timeout:** the theme follows `GRUB_TIMEOUT`; the countdown label and bar update
  automatically. The installer keeps your existing value.
- **Fonts:** regenerate PF2 files with `./src/build-assets.sh` after changing the
  font paths. GRUB theme fonts live in the theme root, not a subdirectory.
- **Background / title:** edit `./src/build-background.sh` and run:

  ```bash
  ./src/build-background.sh /path/to/wallpaper.jpg
  ./src/build-assets.sh
  ./src/preview.sh          # optional mock preview (not a real GRUB render)
  ./validate.sh
  sudo ./install.sh
  ```

- **Resolution:** `theme.txt` uses absolute pixels for a 1920×1080 canvas.
  For other modes, adjust the geometry (and rebuild the background) accordingly.

## Compatibility

The layout was boot‑tested with GRUB 2.12 (UEFI/OVMF) in QEMU at 1920×1080 before
being installed on real hardware. `preview.png` is an actual GRUB screenshot, not
a mockup.

Because the installer never runs `grub-install`, it does not re‑sign or modify the
EFI binary, so it is compatible with Secure Boot setups where the existing GRUB
binary is already trusted.

## Repository layout

```
Miku-HUD-1080p/          GRUB theme (copy this to /boot/grub/themes)
  theme.txt              theme definition (1920×1080)
  background.png         wallpaper + baked HUD chrome
  miku-*.pf2             embedded fonts (regular, bold, small)
  select_*.png           selection row (9-slice)
  progress_*.png         timeout bar frame and fill
  sb_*.png               scrollbar
  terminal_box_*.png     GRUB console frame
src/
  build-background.sh    background + HUD renderer (ImageMagick)
  build-assets.sh        fonts and 9-slice assets
  preview.sh             approximate preview for design iteration
install.sh               validated installer with rollback
restore-default.sh       restores the pre-theme GRUB configuration
validate.sh              static theme validator (GRUB 2.12 property rules)
```

## Credits & license

- **Code, scripts, theme configuration and generated pixmaps** (selection rows,
  progress bar, scrollbar and console frame): MIT — see [LICENSE](LICENSE).
- **Background artwork:** fan art of Hatsune Miku by **nik ibi**; not MIT,
  all rights reserved. See [NOTICE.md](NOTICE.md). The illustration is the
  artist's own work; this project only crops, grades and overlays HUD chrome.
- **Hatsune Miku (character):** © Crypton Future Media, Inc. This is an
  unofficial fan project; it is not affiliated with or endorsed by Crypton.
  The character rights and the fan art rights are separate layers.
- **Fonts:** Caskaydia Cove Nerd Font Mono, SIL Open Font License 1.1
  (Cascadia Code © Microsoft, Nerd Fonts patch © Ryan L McIntyre).
- **Design inspiration:** [Arch-chan Grub / “LINK START”](https://www.gnome-look.org/p/2364522)
  by TomorrowX6. Only the composition idea is reused; no assets are taken from it.
