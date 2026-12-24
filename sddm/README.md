# SDDM

`arch-hypr`: a minimal Tokyo Night login screen for SDDM (Qt 6) with the Arch
logo, based on Omarchy's theme.

- **Enter** logs in; the box and lock icon turn red after a wrong password
- Click the session name to choose another session
- Click the username to choose another user (plain text if there's only one)
- The gear at the bottom left has **Reboot** and **Power off**, with no confirmation
- Up/Down, Enter and Esc work inside an open menu

## Install

On Arch Linux:

```bash
./install.sh
reboot
```

The script:

1. installs `sddm`, `qt6-svg` (for the logo) and `ttf-jetbrains-mono-nerd`
   with pacman, if they're missing
2. copies `arch-hypr/` to `/usr/share/sddm/themes/`, plus the Arch logo from
   `/usr/share/pixmaps/`
3. copies `sddm.conf.d/theme.conf` to `/etc/sddm.conf.d/`, replacing any file
   with that name
4. disables other login managers (LightDM, GDM, greetd, ...) and enables SDDM

Nothing is stopped or started, so your current session keeps running. Run it
again after changing the theme.

## Preview

```bash
sddm-greeter-qt6 --test-mode --theme ./arch-hypr
```

The logo only shows in the installed copy: use
`/usr/share/sddm/themes/arch-hypr` to see it.

## Notes

- For Hyprland, pick **Hyprland (uwsm-managed)** the first time. SDDM remembers
  the last user and session.
- GNOME Keyring unlocks when you log in with your password, but not with autologin.
- Autologin, in `/etc/sddm.conf.d/autologin.conf`:

  ```ini
  [Autologin]
  User=yourname
  Session=hyprland-uwsm
  ```

- For the logo with the "archlinux" text, set `logo` in `install.sh` to
  `/usr/share/pixmaps/archlinux-logo-text-dark.svg` and run it again.
- If the login screen fails, press Ctrl+Alt+F2, log in and check
  `journalctl -u sddm -b`.
- To go back to another login manager, e.g. LightDM:
  `sudo systemctl disable sddm && sudo systemctl enable lightdm`

The theme is MIT licensed, see `arch-hypr/LICENSE`.
