# Hyprland

Hyprland desktop for Arch Linux in the classic Omarchy look: Gruvbox,
round corners, thin borders and a slim top bar.

| Folder | What it is |
|---|---|
| `hypr/` | Hyprland (`hyprland.lua`), lock screen, idle settings |
| `waybar/` | Top bar, and the Caps Lock, GPU and notification scripts |
| `swaync/` | Notifications and the notification panel |
| `fuzzel/` | App launcher |
| `qt/` | Gruvbox colors for Qt apps |
| `swayosd/` | Volume and brightness popups |
| `hyprpolkitagent/` | Size of the password popup (its colors are in `hypr/hyprtoolkit.conf`) |
| `bin/` | Power menu, power mode, and screenshot scripts |
| `applications/` | Extra entries for the app launcher: tmux |

The terminal config is in [`../../alacritty`](../../alacritty), the login screen in
[`../sddm`](../sddm), and the GTK colors and folder color script in
[`../../gtk`](../../gtk), which Ubuntu uses too.

## Install

```bash
./install.sh
```

Run it as your normal user. It:

1. updates the system and installs the packages with pacman
2. enables NetworkManager and Bluetooth
3. links the folders above, `../../alacritty` and `../../gtk` into `~/.config`, the scripts
   into `~/.local/bin`, and the launcher entries into
   `~/.local/share/applications`

Existing configs are kept as `*.bak-<date>`. It's safe to run again.

It doesn't set up a login screen (see `../sddm`) or graphics drivers: with
NVIDIA, install the driver first. At login, choose
**Hyprland (uwsm-managed)**, not plain Hyprland.

Because the config is linked, edit it here and don't move this folder. If you
do move it, run `install.sh` again.

## Keys

| Keys | Action |
|---|---|
| Super + Return / Space | Terminal in tmux / app launcher |
| Super + Escape | Power menu |
| Super + W | Close window |
| Super + T | Toggle floating |
| Super + F / Super + Alt + F | Fullscreen / maximize |
| Super + J / P | Toggle split / pseudo-tile |
| Super + G / Super + Alt + Tab | Group windows / next in group |
| Super + Arrows | Move focus (add Shift to swap windows) |
| Super + - / = | Resize (add Shift for vertical) |
| Super + left / right mouse drag | Move / resize window |
| Super + 1-0 | Go to workspace 1-10 (add Shift to move the window there) |
| Super + Tab | Switch between the last two workspaces |
| Super + Shift + Tab | Workspace to the left |
| Super + N | Notification panel |
| Super + , | Dismiss newest notification (add Shift for all) |
| Super + Ctrl + V | Clipboard history |
| Super + L | Lock |
| Print / Shift + Print | Screenshot a region / the full screen |
| Alt + Shift | Switch between English and Greek |

## Changing things

- **Hyprland** reloads when you save `hyprland.lua`. Check for mistakes with
  `hyprctl configerrors`.
- **Bar:** reload with `pkill -USR2 waybar`.
- **Notifications:** reload with `swaync-client -R && swaync-client -rs`.
- **Monitors:** unknown screens use automatic scaling. To set one yourself, add
  an `hl.monitor` line using its description from `hyprctl monitors`.
- **Keyboard layouts:** `kb_layout` and `kb_options` in `hyprland.lua`. The
  names in the bar are `format-en` and `format-gr` in `waybar/config.jsonc`.
- **Wallpaper:** `../../wallpaper/cozy-fall.jpg`. To use another:
  `ln -sfn /path/to/image.jpg ~/.config/hypr/wallpaper`, then log in again.
- **One machine only:** put settings in `hypr/local.lua`. It's loaded last and
  its errors aren't shown.

`hypr/local.lua` differs per machine, so don't commit it.

Hyprland 0.57 and newer only reads `hyprland.lua`; guides that use
`hyprland.conf` no longer apply.
