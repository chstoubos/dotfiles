#!/usr/bin/env bash
# Installs zsh and what this config uses, links ~/.zshrc and makes zsh the
# login shell. For Arch Linux. Run as your normal user; safe to run again.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="$HOME/.zshrc"

if [ "$EUID" -eq 0 ]; then
  echo "Run this as your normal user. It asks for sudo when needed." >&2
  exit 1
fi

echo ":: Updating the system and installing packages"
sudo pacman -Syu --needed zsh zsh-autosuggestions zsh-syntax-highlighting \
  zsh-completions fzf eza wl-clipboard

echo ":: Linking the config"
if [ "$(readlink -f "$target")" = "$(readlink -f "$here/.zshrc")" ]; then
  echo "   ok      $target"
else
  if [ -e "$target" ] || [ -L "$target" ]; then
    backup="$target.bak-$(date +%Y%m%d-%H%M%S)"
    mv -T "$target" "$backup"
    echo "   backup  $backup"
  fi
  ln -s "$here/.zshrc" "$target"
  echo "   linked  $target"
fi

user="$(id -un)"
case "$(getent passwd "$user" | cut -d: -f7)" in
  */zsh) echo ":: zsh is already your login shell" ;;
  *)
    echo ":: Making zsh your login shell"
    sudo chsh -s /usr/bin/zsh "$user"
    ;;
esac

echo ":: Done. Run 'exec zsh', or log in again."
