#!/usr/bin/env bash
# Installs Neovim and what this config uses, links ~/.config/nvim, installs the
# plugins, parsers and language servers, and checks that it all works.
# For Arch Linux. Run as your normal user; safe to run again.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

if [ "$EUID" -eq 0 ]; then
  echo "Run this as your normal user. It asks for sudo when needed." >&2
  exit 1
fi

packages=(
  neovim
  git curl unzip              # download plugins and tools
  base-devel tree-sitter-cli  # compile parsers and plugins
  npm                         # bash-language-server and prettier
  python                      # basedpyright and debugpy
  clang                       # clang-format
  ripgrep fd                  # searching (Telescope)
  gdb                         # debugging C and C++
  wl-clipboard                # system clipboard on Wayland
  ttf-jetbrains-mono-nerd     # icons
)
echo ":: Updating the system and installing packages"
sudo pacman -Syu --needed "${packages[@]}"

echo ":: Linking the config"
if [ "$(readlink -f "$target")" = "$here" ]; then
  echo "   ok      $target"
else
  if [ -e "$target" ] || [ -L "$target" ]; then
    backup="$target.bak-$(date +%Y%m%d-%H%M%S)"
    mv -T "$target" "$backup"
    echo "   backup  $backup"
  fi
  mkdir -p "$(dirname "$target")"
  ln -s "$here" "$target"
  echo "   linked  $target"
fi

log="$(mktemp --suffix=.log)"
check=(nvim --headless -i NONE -c "luafile $here/check.lua")
echo ":: Installing plugins, parsers and tools"
echo "   The first time takes a few minutes (log: $log)"
# If something fails here, the check below says what
"${check[@]}" --cmd 'let g:install_only = 1' > "$log" 2>&1 || true

echo ":: Checking that everything works"
if "${check[@]}" 2>> "$log"; then
  echo ":: Done. Everything works."
else
  echo "!! Some checks failed, see above. Details: $log" >&2
  exit 1
fi
