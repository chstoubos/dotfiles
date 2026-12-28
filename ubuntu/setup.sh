#!/usr/bin/env bash
# Brings this desktop's look and keys to Ubuntu 24.04 on its own GNOME desktop:
# tiling, numbered workspaces, Gruvbox, and the terminal setup. Ubuntu's login
# and lock screens, kernel and system libraries are left alone.
#
#   ./setup.sh install [--wallpaper FILE]   set it up (safe to run again)
#   ./setup.sh uninstall                    put everything back, but keep the packages
#   ./setup.sh status                       show what it changed
#
# Add --dry-run to install or uninstall to only print what would happen.
# Run as your normal user, inside the GNOME session.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dots="$(dirname "$here")"
config="$HOME/.config"
data="$HOME/.local/share"
bin="$HOME/.local/bin"

# What was changed, for uninstall. One entry per line, fields separated by tabs.
state="$HOME/.local/state/dotfiles-ubuntu"

dry=false
wallpaper="$dots/wallpaper/cozy-fall-1920x1200.jpg"   # --wallpaper picks another

# --- What gets installed --------------------------------------------------------

apt_packages=(
  zsh zsh-autosuggestions zsh-syntax-highlighting tmux btop fzf eza
  git curl unzip xz-utils fontconfig wl-clipboard
  build-essential python3-venv clang-format ripgrep fd-find gdb   # Neovim's tools
  cargo-1.91 libclang-dev                                         # to build tree-sitter
  papirus-icon-theme yaru-theme-icon dconf-cli libglib2.0-bin
  gnome-shell-extension-manager                                   # to manage the extensions by hand
)
snaps=(nvim alacritty)   # Ubuntu's own versions are too old for these configs

# Neovim compiles its syntax parsers with tree-sitter 0.26.1 or newer, and Ubuntu
# has 0.20. Built from source with cargo; this version needs Rust 1.90 or newer.
tree_sitter=0.27.3

# JetBrains Mono with icons, which Ubuntu's own package doesn't have
font_sha256=04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf
font_url=https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz

# GNOME extensions, in the versions for GNOME 46
#   uuid  sha256  version tag on extensions.gnome.org
extensions="
forge@jmmaranan.com                                  04d19cb1cb5684b81eb9cc84be62e18cfcb14ea311c3c4e19930746b5cddfb4e 67175
space-bar@luchrioh                                   6ade875e4423903e73d006139b28af9e98d85e64e7eb9272d98e640390ee60f1 65181
mediacontrols@cliffniff.github.com                   5ecb3ef0e19706b0f9f19aadee7a0b1fe34d8f1ef7bde5a185d32e7a24dd365c 68560
blur-my-shell@aunetx                                 d59eddfe41c3e9c4ef770a93299066a2e92ee65d81415eae069ba5633a0caf0a 80569
user-theme@gnome-shell-extensions.gcampax.github.com 3a81c880cada5b8e18d30f0ec65a16a44bf88cdca51038a0af5ed48e63cbfa98 61748
"
# Ubuntu's own extensions that get in the way: the dock, the window snapping, and the
# desktop icons. Those are a hidden window that follows you to every workspace, so
# Space Bar shows the workspace you just left as if it had a window.
replaced=(ubuntu-dock@ubuntu.com tiling-assistant@ubuntu.com ding@rastersoft.com)

# --- Helpers ----------------------------------------------------------------------

say()  { echo ":: $*"; }
item() { printf '   %-9s%s\n' "$1" "$2"; }
warn() { echo "!! $*" >&2; }
die()  { warn "$*"; exit 1; }

# Runs a command, or only prints it with --dry-run
run() {
  if $dry; then item would "$*"; else "$@"; fi
}

# record <file> <field>...: remembers a change, once
record() {
  local file="$state/$1" line
  shift
  line="$(IFS=$'\t'; echo "$*")"
  $dry && return
  mkdir -p "$state"
  grep -qxF -- "$line" "$file" 2>/dev/null || printf '%s\n' "$line" >> "$file"
}

recorded() { cut -f1 "$state/$1" 2>/dev/null | grep -qxF -- "$2"; }

# claim <path>: says whether we may write to a path, and remembers it as ours.
# Something that was there before is never touched.
claim() {
  if recorded created "$1"; then return 0; fi
  if [ -e "$1" ] || [ -L "$1" ]; then
    item keep "$1 (already there)"
    return 1
  fi
  record created "$1"
}

# link <source> <target>: anything already at the target is kept as a backup
link() {
  local backup=
  if [ -L "$2" ] && [ "$(readlink -f "$2")" = "$(readlink -f "$1")" ]; then
    item ok "$2"
    return
  fi
  if [ -e "$2" ] || [ -L "$2" ]; then
    backup="$2.bak-$(date +%Y%m%d-%H%M%S)"
    run mv -T "$2" "$backup"
    $dry || item backup "$backup"
  fi
  run mkdir -p "$(dirname "$2")"
  run ln -s "$1" "$2"
  recorded links "$2" || record links "$2" "$backup"
  $dry || item linked "$2"
}

# fetch <url> <sha256> <file>
fetch() {
  curl -fL --retry 2 -sS -o "$3" "$1" || die "Couldn't download $1"
  echo "$2  $3" | sha256sum -c --status || die "Wrong checksum, not using it: $1"
}

schemas_of() { echo "$data/gnome-shell/extensions/$1/schemas"; }

# save_key <path>: remembers the current value, the first time only
save_key() { recorded settings "$1" || record settings "$1" "$(dconf read "$1")"; }

# set_key <schema[:path]> <key> <value> [schema folder]
# Saves the current value first. Keys that this GNOME doesn't have are skipped.
set_key() {
  local schema="$1" key="$2" value="$3" folder="${4:-}" path
  local -a dir=()
  [ -z "$folder" ] || dir=(--schemadir "$folder")
  if $dry; then item would "set ${schema%%:*} $key to $value"; return; fi
  case "$schema" in
    *:*) path="${schema#*:}" ;;
    org.freedesktop.ibus.*) path="/desktop/${schema#org.freedesktop.}"; path="${path//.//}/" ;;
    *) path="/${schema//.//}/" ;;
  esac
  if ! gsettings "${dir[@]}" range "$schema" "$key" > /dev/null 2>&1; then
    warn "Skipped, not in this GNOME: ${schema%%:*} $key"
    return
  fi
  save_key "$path$key"
  gsettings "${dir[@]}" set "$schema" "$key" "$value" || warn "Couldn't set ${schema%%:*} $key to $value"
}

# put_back <path>: back to the value from before the first install
put_back() {
  local value
  if $dry || ! recorded settings "$1"; then return; fi
  value="$(awk -F '\t' -v path="$1" '$1 == path { print $2; exit }' "$state/settings")"
  if [ -n "$value" ]; then dconf write "$1" "$value"; else dconf reset "$1"; fi
}

# add_to_list <schema> <key> <value>...: adds to a list setting, keeping what's in it
add_to_list() {
  local schema="$1" key="$2" current list
  shift 2
  current="$(gsettings get "$schema" "$key" 2>/dev/null || echo '@as []')"
  list="$(/usr/bin/python3 - "$current" "$@" <<'PY'
import ast, sys
items = ast.literal_eval(sys.argv[1].removeprefix('@as '))
print(items + [new for new in sys.argv[2:] if new not in items])
PY
)" || die "Couldn't read the current value of $schema $key"
  set_key "$schema" "$key" "$list"
}

# gsettings reports success even when nothing gets saved, so try it first
check_settings_work() {
  local key=/org/dotfiles-ubuntu/test value="'$$'" saved
  dconf write "$key" "$value" 2>/dev/null || true
  saved="$(dconf read "$key" 2>/dev/null || true)"
  dconf reset "$key" 2>/dev/null || true
  [ "$saved" = "$value" ] ||
    die "Settings can't be saved. Check who owns this folder, it should be you: $(ls -ld "$config/dconf" 2>&1)"
}

# Is every extension really switched on in the saved settings?
check_extensions_saved() {
  local uuid saved
  saved="$(dconf read /org/gnome/shell/enabled-extensions)"
  for uuid in "$@"; do
    [[ $saved == *"'$uuid'"* ]] || die "GNOME's extension list wasn't saved. It is now: $saved"
  done
}

preflight() {
  [ "$EUID" -ne 0 ] || die "Run this as your normal user. It asks for sudo when needed."
  local id version
  id="$(. /etc/os-release && echo "$ID")"
  version="$(. /etc/os-release && echo "${VERSION_ID:-}")"
  [ "$id" = ubuntu ] && [ "$version" = 24.04 ] ||
    die "This is for Ubuntu 24.04, and this is $id $version."
  [ "$(uname -m)" = x86_64 ] || die "The downloads are for x86_64 only."
  [[ ${XDG_CURRENT_DESKTOP:-} == *GNOME* ]] || die "Run this inside the GNOME session."
}

# --- Install ------------------------------------------------------------------------

install_packages() {
  say "Installing packages"
  local package
  local -a missing=()
  for package in "${apt_packages[@]}"; do
    dpkg-query -W -f '${Status}' "$package" 2>/dev/null | grep -q 'ok installed' || missing+=("$package")
  done
  if [ ${#missing[@]} -gt 0 ]; then
    # Only adds what's missing. It doesn't upgrade the system.
    run sudo apt-get update
    run sudo apt-get install -y --no-upgrade "${missing[@]}"
    for package in "${missing[@]}"; do record apt "$package"; done
  else
    item ok "apt packages"
  fi

  for package in "${snaps[@]}"; do
    if snap list "$package" > /dev/null 2>&1; then item ok "snap $package"; continue; fi
    run sudo snap install "$package" --classic
    record snap "$package"
  done
  # For Neovim's Bash language server. Any npm that's already there is used.
  if ! command -v npm > /dev/null && [ ! -d "$HOME/.nvm" ]; then
    run sudo snap install node --classic --channel=24/stable
    record snap node
  fi
}

install_tree_sitter() {
  say "Building tree-sitter with cargo (this takes a few minutes)"
  if recorded finished "tree-sitter-$tree_sitter"; then item ok "tree-sitter $tree_sitter"; return; fi
  if ! $dry; then
    mkdir -p "$bin"
    claim "$bin/tree-sitter" || return 0
  fi
  # Built in the temporary folder, so only the program itself is left behind
  run env CARGO_HOME="$tmp/cargo" cargo-1.91 install --quiet --locked \
    --root "$tmp/tree-sitter" "tree-sitter-cli@$tree_sitter" || die "Couldn't build tree-sitter, see above"
  run install -m 755 "$tmp/tree-sitter/bin/tree-sitter" "$bin/tree-sitter"
  record finished "tree-sitter-$tree_sitter"
  $dry || item installed "tree-sitter $tree_sitter"
}

install_font() {
  say "Installing the font"
  local folder="$data/fonts/JetBrainsMonoNerd"
  if recorded finished "font-$font_sha256"; then item ok "$folder"; return; fi
  if $dry; then item would "download $font_url"; return; fi
  claim "$folder" || return 0
  fetch "$font_url" "$font_sha256" "$tmp/font.tar.xz"
  mkdir -p "$folder"
  tar -xJf "$tmp/font.tar.xz" -C "$folder" --no-same-owner
  fc-cache -f "$data/fonts"
  record finished "font-$font_sha256"
  item installed "$folder"
}

# Ubuntu calls fd "fdfind"
link_fd() {
  if $dry || command -v fd > /dev/null; then return; fi
  mkdir -p "$bin"
  if claim "$bin/fd"; then ln -sfn /usr/bin/fdfind "$bin/fd"; fi
}

install_configs() {
  say "Linking the configs"
  link "$dots/zsh/.zshrc" "$HOME/.zshrc"
  link "$dots/tmux" "$config/tmux"
  link "$dots/nvim" "$config/nvim"
  link "$dots/alacritty" "$config/alacritty"
  link "$dots/gtk/gtk.css" "$config/gtk-3.0/gtk.css"
  link "$dots/gtk/gtk.css" "$config/gtk-4.0/gtk.css"
  link "$here/shell-theme" "$data/themes/Gruvbox-Shell/gnome-shell"
  if [ -e "$HOME/.tmux.conf" ]; then warn "$HOME/.tmux.conf is also there, and tmux reads both"; fi

  say "Installing the tmux plugins"
  # tmux.conf starts TPM from ~/.tmux. TPM keeps the plugins next to tmux.conf,
  # which is in the dotfiles (ignored by git).
  local tpm="$HOME/.tmux/plugins/tpm"
  if [ -d "$tpm" ]; then
    item ok "$tpm"
  elif claim "$tpm"; then
    [ -e "$dots/tmux/plugins" ] || record created "$dots/tmux/plugins"
    run git clone -q --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
    if ! $dry; then
      "$tpm/bin/install_plugins" > "$tmp/tpm.log" 2>&1 ||
        warn "Some tmux plugins failed. In tmux, press Ctrl+S, then Shift+I"
    fi
  fi
}

install_neovim() {
  say "Installing Neovim's plugins, parsers and tools (the first time takes a few minutes)"
  if $dry; then item would "run nvim/check.lua"; return; fi
  local log="$state/nvim.log" folder node
  # npm from nvm is only on the PATH in your own shell
  node="$(find "$HOME/.nvm/versions/node" -mindepth 2 -maxdepth 2 -name bin 2>/dev/null | sort -V | tail -n 1)" || true
  [ -z "$node" ] || PATH="$node:$PATH"
  for folder in "$data/nvim" "$HOME/.local/state/nvim"; do
    [ -e "$folder" ] || record created "$folder"
  done
  local -a check=(nvim --headless -i NONE -c "luafile $dots/nvim/check.lua")
  "${check[@]}" --cmd 'let g:install_only = 1' > "$log" 2>&1 < /dev/null || true
  "${check[@]}" 2>> "$log" < /dev/null || warn "Some Neovim checks failed, see above. Details: $log"
}

compile_schemas() {
  local tool
  for tool in glib-compile-schemas /usr/lib/x86_64-linux-gnu/glib-2.0/glib-compile-schemas; do
    if command -v "$tool" > /dev/null; then "$tool" "$1"; return; fi
  done
  die "glib-compile-schemas not found"
}

# patch_extension <uuid> <patch file>: applies a fix from here, once
patch_extension() {
  local folder="$data/gnome-shell/extensions/$1" name
  name="$(basename "$2")"
  [ -d "$folder" ] || return 0
  if patch -d "$folder" -p1 -R --dry-run -s < "$2" > /dev/null 2>&1; then
    item ok "$1 has $name"
  elif ! patch -d "$folder" -p1 --forward --dry-run -s < "$2" > /dev/null 2>&1; then
    warn "Couldn't patch $1 with $name. Another version may not need it."
  elif $dry; then
    item would "patch $1 with $name"
  else
    patch -d "$folder" -p1 --forward --no-backup-if-mismatch -s < "$2"
    item patched "$1 with $name"
  fi
}

install_extensions() {
  say "Installing GNOME extensions"
  local uuid sum tag folder
  local -a ours=()
  while read -r uuid sum tag; do
    [ -n "$uuid" ] || continue
    ours+=("$uuid")
    folder="$data/gnome-shell/extensions/$uuid"
    if [ -d "$folder" ]; then item ok "$uuid"; continue; fi
    if $dry; then item would "install $uuid"; continue; fi
    fetch "https://extensions.gnome.org/download-extension/$uuid.shell-extension.zip?version_tag=$tag" "$sum" "$tmp/$uuid.zip"
    # Unpacked elsewhere first, so a failure doesn't leave half an extension
    unzip -q "$tmp/$uuid.zip" -d "$tmp/$uuid"
    compile_schemas "$tmp/$uuid/schemas"
    record extensions "$uuid"
    mkdir -p "$(dirname "$folder")"
    mv -T "$tmp/$uuid" "$folder"
    item installed "$uuid"
  done <<< "$extensions"
  # Forge 89 floats a window with Super + T but can't tile it again
  patch_extension forge@jmmaranan.com "$here/forge-float-toggle.patch"

  # Our own: the Ubuntu logo that opens the apps, and no workspace popup
  link "$here/logo-button" "$data/gnome-shell/extensions/ubuntu-logo@dotfiles"
  link "$here/no-workspace-popup" "$data/gnome-shell/extensions/no-workspace-popup@dotfiles"
  ours+=(ubuntu-logo@dotfiles no-workspace-popup@dotfiles)

  add_to_list org.gnome.shell enabled-extensions "${ours[@]}"
  add_to_list org.gnome.shell disabled-extensions "${replaced[@]}"
  set_key org.gnome.shell disable-user-extensions false
  $dry || check_extensions_saved "${ours[@]}"
}

set_extensions() {
  say "Setting up the extensions"
  local s=org.gnome.shell.extensions f

  # Tiling: gaps and a thin accent border, like Hyprland
  f="$(schemas_of forge@jmmaranan.com)"
  set_key $s.forge window-gap-size 5 "$f"
  set_key $s.forge focus-border-size 2 "$f"
  set_key $s.forge focus-border-color 'rgba(125, 174, 163, 1)' "$f"
  set_key $s.forge split-border-toggle false "$f"
  set_key $s.forge css-last-update 37 "$f"      # keeps Forge from replacing the colors below
  local css="$config/forge/stylesheet/forge/stylesheet.css"
  if $dry; then
    item would "write $css"
  elif claim "$config/forge"; then
    mkdir -p "$(dirname "$css")"
    sed -e 's/rgba(236, 94, 94, /rgba(125, 174, 163, /g' -e 's/border-width: 3px/border-width: 2px/g' \
        -e 's/border-radius: 14px/border-radius: 12px/g' "${f%/schemas}/stylesheet.css" > "$css"
  fi

  # Workspace numbers: the current one is filled, empty ones are dimmed
  f="$(schemas_of space-bar@luchrioh)"
  local a=$s.space-bar.appearance
  set_key $s.space-bar.behavior always-show-numbers true "$f"
  set_key $a active-workspace-background-color 'rgba(212,190,152,1)' "$f"
  set_key $a active-workspace-text-color 'rgba(40,40,40,1)' "$f"
  set_key $a active-workspace-border-radius 5 "$f"
  set_key $a inactive-workspace-text-color-active true "$f"
  set_key $a inactive-workspace-text-color 'rgba(212,190,152,1)' "$f"
  set_key $a empty-workspace-text-color 'rgba(212,190,152,0.5)' "$f"
  set_key $a workspace-margin 2 "$f"

  # App icon, play/pause, then artist and title. A click plays or pauses.
  f="$(schemas_of mediacontrols@cliffniff.github.com)"
  local m=$s.mediacontrols key
  set_key $m extension-position Left "$f"
  set_key $m extension-index 5 "$f"
  set_key $m elements-order "['ICON', 'CONTROLS', 'LABEL']" "$f"
  set_key $m labels-order "['ARTIST', '-', 'TITLE']" "$f"
  set_key $m label-width 320 "$f"
  for key in next previous seek-forward seek-backward; do
    set_key $m show-control-icons-$key false "$f"
  done
  set_key $m mouse-action-left PLAY_PAUSE "$f"
  set_key $m mouse-action-middle NONE "$f"
  set_key $m mouse-action-right SHOW_POPUP_MENU "$f"

  # Blur behind the bar only. Its color comes from shell-theme/.
  f="$(schemas_of blur-my-shell@aunetx)"
  set_key $s.blur-my-shell.panel override-background false "$f"
  set_key $s.blur-my-shell.popup blur false "$f"
  set_key $s.blur-my-shell.lockscreen blur false "$f"

  set_key $s.user-theme name Gruvbox-Shell "$(schemas_of user-theme@gnome-shell-extensions.gcampax.github.com)"
}

set_look() {
  say "Setting the look"
  local i=org.gnome.desktop.interface uri
  # Not named after Papirus: Ubuntu would find a snap called icon-theme-papirus,
  # and offer to install it at every login without ever being satisfied
  if $dry; then
    item would "make yellow Papirus folders"
  elif claim "$data/icons/Gruvbox-Folders"; then
    save_key /org/gnome/desktop/interface/icon-theme        # the script below switches it
    "$dots/gtk/hypr-folder-color" yellow Gruvbox-Folders || warn "Couldn't color the folders"
    [ "$(gsettings get $i icon-theme)" = "'Gruvbox-Folders'" ] ||
      warn "The icon theme isn't Gruvbox-Folders. Is the gtk folder of the dotfiles up to date?"
  fi
  set_key $i color-scheme prefer-dark
  set_key $i gtk-theme Yaru-prussiangreen-dark             # Ubuntu's own, in the closest accent
  put_back /org/gnome/desktop/interface/monospace-font-name # an earlier version changed it
  set_key $i clock-show-weekday true
  uri="$(/usr/bin/python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).resolve().as_uri())' "$wallpaper")"
  set_key org.gnome.desktop.background picture-uri "$uri"
  set_key org.gnome.desktop.background picture-uri-dark "$uri"
  set_key org.gnome.desktop.background picture-options zoom
}

# custom_key <id> <name> <keys> <command>
custom_key() {
  local media=org.gnome.settings-daemon.plugins.media-keys
  local path="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/dotfiles-$1/"
  add_to_list $media custom-keybindings "$path"
  set_key "$media.custom-keybinding:$path" name "$2"
  set_key "$media.custom-keybinding:$path" binding "$3"
  set_key "$media.custom-keybinding:$path" command "$4"
}

set_shortcuts() {
  say "Setting the shortcuts"
  local wm=org.gnome.desktop.wm.keybindings shell=org.gnome.shell.keybindings
  local mutter=org.gnome.mutter
  local n key f k direction arrow

  # Ten fixed workspaces: Super + 1-0, with Shift to move the window
  set_key $mutter dynamic-workspaces false
  set_key org.gnome.desktop.wm.preferences num-workspaces 10
  # Workspaces on the main monitor only: the other one keeps its windows on every
  # workspace. Forge can't tile that one properly: it files each window under the
  # workspace that was open, so switching can leave windows overlapping there.
  set_key $mutter workspaces-only-on-primary true
  # Ubuntu's dock has its own Super + number and Super + Shift + number
  set_key org.gnome.shell.extensions.dash-to-dock hot-keys false
  for n in {1..10}; do
    key=$((n % 10))
    [ "$n" = 10 ] || set_key $shell switch-to-application-$n '[]'
    set_key $wm switch-to-workspace-$n "['<Super>$key']"
    set_key $wm move-to-workspace-$n "['<Super><Shift>$key']"
  done
  set_key $wm switch-to-workspace-left "['<Super><Shift>Tab', '<Super>Page_Up', '<Control><Alt>Left']"
  # Alt + Tab: the apps on this workspace, instead of Ubuntu's windows. Frees Super + Tab.
  set_key $wm switch-applications "['<Alt>Tab']"
  set_key $wm switch-applications-backward "['<Shift><Alt>Tab']"
  set_key $wm switch-windows '[]'
  set_key $wm switch-windows-backward '[]'
  set_key org.gnome.shell.app-switcher current-workspace-only true

  # Windows
  set_key $wm close "['<Super>w', '<Alt>F4']"
  set_key $wm toggle-fullscreen "['<Super>f']"
  set_key $wm toggle-maximized "['<Super><Alt>f']"
  set_key org.gnome.desktop.wm.preferences resize-with-right-button true
  set_key $mutter edge-tiling false                         # Forge does the tiling

  # Free Super + arrows for Forge. Moving to another monitor also gets Ctrl.
  set_key $mutter.keybindings toggle-tiled-left '[]'
  set_key $mutter.keybindings toggle-tiled-right '[]'
  set_key $wm maximize '[]'
  set_key $wm unmaximize '[]'
  for arrow in Left Right Up Down; do
    set_key $wm "move-to-monitor-${arrow,,}" "['<Super><Ctrl><Shift>$arrow']"
  done

  # Apps, notifications, languages (Alt + Space, or Alt + Shift like on Hyprland)
  # This also frees Super + Space. It has to be GNOME's own shortcut: the keyboard
  # option grp:alt_shift_toggle can switch without the bar noticing.
  set_key $wm activate-window-menu '[]'                     # was Alt + Space
  set_key $wm switch-input-source "['<Alt>space', '<Alt>Shift_L', '<Shift>Alt_L', 'XF86Keyboard']"
  set_key $wm switch-input-source-backward "['<Shift><Alt>space', '<Shift>XF86Keyboard']"
  put_back /org/gnome/desktop/input-sources/xkb-options     # an earlier version set that option
  set_key org.gnome.desktop.input-sources sources "$(/usr/bin/python3 - "$(gsettings get org.gnome.desktop.input-sources sources)" <<'PY'
import ast, sys
sources = ast.literal_eval(sys.argv[1].removeprefix('@a(ss) ')) or [('xkb', 'us')]
print(sources if ('xkb', 'gr') in sources else sources + [('xkb', 'gr')])
PY
)"
  set_key org.freedesktop.ibus.general.hotkey triggers '[]' # was Super + Space
  set_key $shell toggle-overview "['<Super>space']"
  set_key $shell toggle-message-tray "['<Super>n']"
  set_key $shell focus-active-notification '[]'

  # Super + Return: terminal in tmux. Super + Escape: power off or restart.
  custom_key terminal 'Terminal in tmux' '<Super>Return' "alacritty -e $HOME/.config/tmux/open.sh"
  set_key org.gnome.settings-daemon.plugins.media-keys terminal '[]' # was Ctrl + Alt + T
  custom_key power 'Power off' '<Super>Escape' 'gnome-session-quit --power-off'
  set_key $mutter.wayland.keybindings restore-shortcuts '[]' # was Super + Escape

  # Space Bar: the last two workspaces. The numbers are GNOME's own, above.
  f="$(schemas_of space-bar@luchrioh)"
  k=org.gnome.shell.extensions.space-bar.shortcuts
  set_key $k enable-activate-workspace-shortcuts false "$f"
  # Sets the same Super + Shift + 1-0 as above. If it's off, Space Bar may clear them.
  set_key $k enable-move-to-workspace-shortcuts true "$f"
  set_key $k activate-previous-key "['<Super>Tab']" "$f"
  set_key $k activate-empty-key '[]' "$f"
  set_key $k open-menu '[]' "$f"

  # Forge: arrows instead of h j k l, which leaves Super + L for locking
  f="$(schemas_of forge@jmmaranan.com)"
  k=org.gnome.shell.extensions.forge.keybindings
  for arrow in Left Right Up Down; do
    direction="${arrow,,}"
    set_key $k "window-focus-$direction" "['<Super>$arrow']" "$f"
    set_key $k "window-swap-$direction" "['<Super><Shift>$arrow']" "$f"
    set_key $k "window-move-$direction" '[]' "$f"
  done
  set_key $k window-toggle-float "['<Super>t']" "$f"
  set_key $k con-split-layout-toggle "['<Super>j']" "$f"
  set_key $k con-tabbed-layout-toggle "['<Super>g']" "$f"
  set_key $k window-resize-right-decrease "['<Super>minus']" "$f"
  set_key $k window-resize-right-increase "['<Super>equal']" "$f"
  set_key $k window-resize-bottom-decrease "['<Super><Shift>minus']" "$f"
  set_key $k window-resize-bottom-increase "['<Super><Shift>equal']" "$f"
  set_key $k window-swap-last-active '[]' "$f"              # was Super + Return
  set_key $k prefs-tiling-toggle '[]' "$f"                  # was Super + W
  # Ctrl + Alt + C, D, E, G and T. Snapping a window also saves "always float" for
  # its whole app, for good. That stops the app tiling, even in new windows.
  for key in center one-third-left one-third-right two-third-left two-third-right; do
    set_key $k "window-snap-$key" '[]' "$f"
  done
}

login_shell() { getent passwd "$(id -un)" | cut -d: -f7; }

install_shell() {
  case "$(login_shell)" in
    */zsh) item ok "zsh is your login shell" ;;
    *)
      say "Making zsh your login shell"
      record shell "$(login_shell)"
      run sudo chsh -s /usr/bin/zsh "$(id -un)" || warn "Couldn't change the login shell"
      ;;
  esac
}

do_install() {
  [ -f "$wallpaper" ] || die "No such wallpaper: $wallpaper"
  install_packages
  $dry || check_settings_work
  install_tree_sitter
  install_font
  link_fd
  install_configs
  install_extensions
  set_extensions
  set_look
  set_shortcuts
  install_shell
  install_neovim
  if $dry; then say "Nothing was changed."; return; fi
  # Ubuntu's check for missing theme snaps only reads the theme when it starts
  systemctl --user try-restart snap.snapd-desktop-integration.snapd-desktop-integration.service 2>/dev/null || true
  local key
  for key in switch-to-workspace-2 move-to-workspace-2; do
    [[ $(gsettings get org.gnome.desktop.wm.keybindings $key) == *'<Super>'*2* ]] ||
      warn "The $key shortcut didn't stay set"
  done
  say "Done. Log out and back in: the extensions only start then."
}

# --- Uninstall ------------------------------------------------------------------------

do_uninstall() {
  [ -d "$state" ] || die "Nothing to uninstall: $state isn't there."
  local path value backup name old
  local -a names=()

  $dry || check_settings_work
  say "Restoring the settings"
  while IFS=$'\t' read -r path value; do
    if [ -n "$value" ]; then run dconf write "$path" "$value"; else run dconf reset "$path"; fi
  done < <(cat "$state/settings" 2>/dev/null)

  say "Removing the extensions"
  while read -r name; do
    run rm -rf -- "$data/gnome-shell/extensions/${name:?}"
    item removed "$name"
  done < <(cat "$state/extensions" 2>/dev/null)

  say "Restoring your own configs"
  while IFS=$'\t' read -r path backup; do
    # Only our links: something you've put there since is kept
    if [ -L "$path" ] && [[ $(readlink "$path") == "$dots"/* ]]; then
      run rm -- "$path"
    elif [ -e "$path" ]; then
      warn "Kept, it's no longer our link: $path${backup:+ (your old one: $backup)}"
      continue
    fi
    if [ -n "$backup" ] && [ -e "$backup" ]; then run mv -T "$backup" "$path"; item restored "$path"; fi
  done < <(cat "$state/links" 2>/dev/null)

  say "Removing downloaded files"
  while read -r path; do
    case "$path" in
      "$HOME"/*/*) run rm -rf -- "$path" ;;
      *) warn "Skipped an unexpected path: $path" ;;
    esac
  done < <(cat "$state/created" 2>/dev/null)
  $dry || fc-cache -f "$data/fonts" 2>/dev/null || true

  if [ -s "$state/shell" ]; then
    old="$(head -n 1 "$state/shell")"
    say "Setting your login shell back to $old"
    run sudo chsh -s "$old" "$(id -un)" || die "Couldn't change the login shell. Run this again."
  fi

  mapfile -t names < <(cat "$state/apt" "$state/snap" 2>/dev/null)
  [ ${#names[@]} -eq 0 ] || say "Left installed: ${names[*]}"

  if $dry; then say "Nothing was changed."; return; fi
  rm -rf -- "${state:?}"
  say "Done. Log out and back in."
}

do_status() {
  [ -d "$state" ] || { say "Not installed."; return; }
  local name
  for name in apt snap extensions links created shell; do
    [ -s "$state/$name" ] || continue
    say "$name"
    cut -f1 "$state/$name" | sed 's/^/   /'
  done
  say "settings: $(wc -l < "$state/settings" 2>/dev/null || echo 0) changed"
}

# --- Options ----------------------------------------------------------------------------

usage() { sed -n '/^# Brings/,/^# Run as/{s/^# \{0,1\}//;p}' "${BASH_SOURCE[0]}"; }

action=
while [ $# -gt 0 ]; do
  case "$1" in
    install|uninstall|status) [ -z "$action" ] || die "Choose one: install, uninstall or status"; action="$1" ;;
    --wallpaper) [ $# -gt 1 ] || die "--wallpaper needs a file"; wallpaper="$2"; shift ;;
    --dry-run) dry=true ;;
    -h|--help) usage; exit ;;
    *) usage >&2; die "Unknown option: $1" ;;
  esac
  shift
done
[ -n "$action" ] || { usage; exit 1; }

preflight
export PATH="$bin:/snap/bin:$PATH"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
"do_$action"
