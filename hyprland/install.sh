#!/usr/bin/env bash
# Installs Hyprland and everything this config uses, then links the config
# into place. For Arch Linux. Run as your normal user; safe to run again.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stamp="$(date +%Y%m%d-%H%M%S)"

if [ "$EUID" -eq 0 ]; then
  echo "Run this as your normal user. It asks for sudo when needed." >&2
  exit 1
fi

pkgs=(
  # Hyprland and session
  hyprland uwsm xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  hyprlock hypridle hyprpicker hyprpolkitagent qt5-wayland qt6-wayland
  # bar, notifications, launcher, wallpaper, volume popups
  waybar swaync libnotify fuzzel swaybg swayosd
  # fonts and icons
  ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji adwaita-icon-theme
  # audio, network, bluetooth, and the tools the bar icons open
  pipewire pipewire-pulse pipewire-alsa wireplumber pamixer playerctl wiremix
  networkmanager bluez bluez-utils bluetui brightnessctl
  # screenshots and clipboard
  grim slurp wl-clipboard cliphist
  # apps with a shortcut or menu entry
  alacritty tmux firefox nautilus btop neovim
)

# Laptops only: power modes, for the menu on the battery icon
laptop=false
if compgen -G "/sys/class/power_supply/BAT*" > /dev/null; then
  laptop=true
  pkgs+=(power-profiles-daemon python-gobject)
fi

echo ":: Updating the system and installing packages"
sudo pacman -Syu --needed "${pkgs[@]}"

echo ":: Enabling NetworkManager and Bluetooth"
sudo systemctl enable --now NetworkManager.service bluetooth.service
if $laptop; then
  sudo systemctl enable --now power-profiles-daemon.service
fi

# link <source> <target>: anything already at the target is kept as a backup
link() {
  if [ "$(readlink -f "$2")" = "$(readlink -f "$1")" ]; then
    echo "   ok      $2"
    return
  fi
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] || [ -L "$2" ]; then
    mv -T "$2" "$2.bak-$stamp"
    echo "   backup  $2.bak-$stamp"
  fi
  ln -s "$1" "$2"
  echo "   linked  $2"
}

echo ":: Linking the config"
for dir in hypr waybar swaync fuzzel swayosd hyprpolkitagent; do
  link "$here/$dir" "$HOME/.config/$dir"
done
link "$(dirname "$here")/alacritty" "$HOME/.config/alacritty"
for script in "$here"/bin/*; do
  link "$script" "$HOME/.local/bin/$(basename "$script")"
done
for entry in "$here"/applications/*.desktop; do
  link "$entry" "$HOME/.local/share/applications/$(basename "$entry")"
done
link "$here/applications/tmux.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/tmux.svg"

if [ ! -e "$HOME/.config/hypr/wallpaper" ]; then
  echo "!! No wallpaper set. To set one:"
  echo "   ln -s /path/to/image.jpg ~/.config/hypr/wallpaper"
fi

echo ":: Done. Log out and choose \"Hyprland (uwsm-managed)\"."
