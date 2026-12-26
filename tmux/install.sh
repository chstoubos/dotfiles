#!/usr/bin/env bash
# Installs tmux and its plugin manager (TPM), links ~/.config/tmux to this
# folder, installs the plugins listed in tmux.conf and loads the config.
# For Arch Linux and Ubuntu. Run as your normal user; safe to run again.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="$HOME/.config/tmux"
tpm="$HOME/.tmux/plugins/tpm"   # where tmux.conf starts it from

if [ "$EUID" -eq 0 ]; then
  echo "Run this as your normal user. It asks for sudo when needed." >&2
  exit 1
fi

packages=(
  tmux
  git            # downloads the plugins
  zsh            # the shell tmux.conf opens
  wl-clipboard   # copying to the system clipboard
)
echo ":: Installing packages"
if command -v pacman > /dev/null; then
  sudo pacman -Syu --needed "${packages[@]}"
elif command -v apt-get > /dev/null; then
  sudo apt-get update
  sudo apt-get install -y --no-upgrade "${packages[@]}"
else
  echo "Needs pacman or apt. Install these yourself: ${packages[*]}" >&2
  exit 1
fi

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
if [ -e "$HOME/.tmux.conf" ]; then
  echo "!! ~/.tmux.conf is there too, and tmux reads both. Remove it if you don't need it." >&2
fi

echo ":: Installing the plugin manager"
if [ -e "$tpm/tpm" ]; then
  echo "   ok      $tpm"
else
  git clone -q --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
  echo "   cloned  $tpm"
fi

# Where TPM puts the plugins. A running tmux may still have an older folder set.
export TMUX_PLUGIN_MANAGER_PATH="$target/plugins/"

# Loads the config into tmux if it's running. If not, tmux reads it on start.
load_config() {
  if tmux list-sessions > /dev/null 2>&1; then
    tmux set-environment -g TMUX_PLUGIN_MANAGER_PATH "$TMUX_PLUGIN_MANAGER_PATH"
    tmux source-file "$target/tmux.conf"
  fi
}

echo ":: Installing the plugins"
load_config
"$tpm/bin/install_plugins" | sed 's/^/   /' || true   # checked below
load_config   # starts the new plugins

missing=()
while read -r plugin; do
  [ -d "$target/plugins/$(basename "$plugin" .git)" ] || missing+=("$plugin")
done < <(sed -nE "s/^[[:space:]]*set(-option)? +-g +@plugin +['\"]([^'\"]+)['\"].*/\2/p" "$here/tmux.conf")
if [ ${#missing[@]} -gt 0 ]; then
  echo "!! Not installed: ${missing[*]}" >&2
  exit 1
fi

echo ":: Done."
