#!/usr/bin/env bash
# Shows GNOME's shortcuts next to Ubuntu's stock ones, the enabled extensions'
# (Forge, Space Bar) included. It only reads, it changes nothing.
#
#   ./shortcuts.sh              the shortcuts that differ from stock
#   ./shortcuts.sh all          every shortcut and its keys
#   ./shortcuts.sh find KEYS    what uses a whole shortcut, e.g. find '<Ctrl><Alt>d',
#                               or any shortcut with part of one, e.g. find Return
#
# "Stock" is what Ubuntu ships, read from the installed schemas. To put one back:
#   gsettings reset SCHEMA KEY
# and for an extension's, add --schemadir with its schemas folder, for example
#   gsettings --schemadir ~/.local/share/gnome-shell/extensions/forge@jmmaranan.com/schemas reset ...
set -euo pipefail

gnome_schemas=(
  org.gnome.desktop.wm.keybindings              # windows, workspaces, Alt + Tab, languages
  org.gnome.shell.keybindings                   # overview, notifications, screenshots
  org.gnome.mutter.keybindings                  # GNOME's own tiling
  org.gnome.mutter.wayland.keybindings
  org.gnome.settings-daemon.plugins.media-keys  # media keys and launchers
)
# Not shortcuts, but they change what some of them do
related=(
  "org.gnome.mutter overlay-key"
  "org.gnome.shell.app-switcher current-workspace-only"
  "org.gnome.shell.window-switcher current-workspace-only"
  "org.gnome.desktop.input-sources xkb-options"
)
extensions="$HOME/.local/share/gnome-shell/extensions"
media=org.gnome.settings-daemon.plugins.media-keys

usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

mode="${1:-changed}"
text=
case "$mode" in
  changed | all) ;;
  find) text="${2:-}"; [ -n "$text" ] || usage 1 ;;
  -h | --help | help) usage ;;
  *) usage 1 ;;
esac

# Each list below is one line per key, tab-separated: key, current value, stock
# value, 1 if the two are the same keys, and the current value written the same
# way every time (for find)

# schema_rows <schema> [schemas folder]
schema_rows() {
  local schema="$1"
  local -a dir=()
  [ -z "${2:-}" ] || dir=(--schemadir "$2")
  LC_ALL=C join -t $'\t' \
    <(gsettings "${dir[@]}" list-recursively "$schema" | as_rows "$schema") \
    <(GSETTINGS_BACKEND=memory gsettings "${dir[@]}" list-recursively "$schema" | as_rows "$schema") |
    mark_same
}

# Adds the last column. <Ctrl>, <Control> and <Primary> are the same key, and
# the order of the modifiers or of the list doesn't matter: Forge's settings
# page rewrites its shortcuts that way without changing them.
mark_same() {
  awk -F '\t' -v OFS='\t' '
    function canon(v,   n, items, i, j, k, it, m, mods, nm, out) {
      sub(/^@as /, "", v)
      if (v !~ /^\[.*\]$/) return v
      n = split(substr(v, 2, length(v) - 2), items, /, /)
      for (i = 1; i <= n; i++) {
        it = items[i]; gsub(/\047/, "", it); nm = 0
        while (match(it, /^<[^>]+>/)) {
          m = tolower(substr(it, 2, RLENGTH - 2)); it = substr(it, RLENGTH + 1)
          if (m == "ctrl" || m == "primary") m = "control"
          mods[++nm] = m
        }
        for (j = 2; j <= nm; j++) { m = mods[j]; for (k = j - 1; k > 0 && mods[k] > m; k--) mods[k + 1] = mods[k]; mods[k + 1] = m }
        items[i] = ""
        for (j = 1; j <= nm; j++) items[i] = items[i] "<" mods[j] ">"
        items[i] = items[i] it
      }
      for (j = 2; j <= n; j++) { m = items[j]; for (k = j - 1; k > 0 && items[k] > m; k--) items[k + 1] = items[k]; items[k + 1] = m }
      out = ""
      for (i = 1; i <= n; i++) out = out (i > 1 ? "," : "") items[i]
      return out
    }
    { print $1, $2, $3, (canon($2) == canon($3)), canon($2) }'
}

# "schema key value" lines to "key<tab>value", sorted for join
as_rows() {
  awk -v schema="$1" '$1 == schema { key = $2; sub(/^[^ ]+ [^ ]+ /, ""); print key "\t" $0 }' |
    LC_ALL=C sort -t $'\t' -k1,1
}

related_rows() {
  local item schema key
  for item in "${related[@]}"; do
    read -r schema key <<< "$item"
    gsettings range "$schema" "$key" > /dev/null 2>&1 || continue
    printf '%s %s\t%s\t%s\n' "$schema" "$key" "$(gsettings get "$schema" "$key")" \
      "$(GSETTINGS_BACKEND=memory gsettings get "$schema" "$key")"
  done | mark_same
}

# Prints "schema<tab>folder" for each shortcut schema of the enabled extensions
extension_schemas() {
  local uuid dir
  for uuid in $(gnome-extensions list --enabled 2> /dev/null); do
    dir="$extensions/$uuid/schemas"
    [ -d "$dir" ] || continue
    grep -ohE '<schema [^>]*id="[^"]+"' "$dir"/*.gschema.xml 2> /dev/null |
      sed -E 's/.*id="([^"]+)".*/\1/' | grep -iE 'keybinding|shortcut' |
      while read -r schema; do printf '%s\t%s\n' "$schema" "$dir"; done
  done
}

# show <title>: prints the rows on stdin that this mode asks for, under the title
show() {
  local title="$1" key now stock same written shown=false
  while IFS=$'\t' read -r key now stock same written; do
    [ "$key" != custom-keybindings ] || continue   # listed on their own, below
    case "$mode" in
      changed) [ "$same" = 0 ] || continue ;;
      find) matches "$written" || continue ;;
    esac
    if ! $shown; then echo "$title"; shown=true; fi
    if [ "$same" = 1 ]; then
      printf '  %s: %s\n' "$key" "$now"
    else
      printf '  %s: %s  (stock: %s)\n' "$key" "$now" "$stock"
    fi
  done
  if $shown; then echo; fi
}

unquote() { local v="${1#\'}"; echo "${v%\'}"; }

# written <value>: the value the way find compares it, so <Ctrl><Alt>d finds <Control><Alt>d
written() { printf 'key\t%s\t\n' "$1" | mark_same | cut -f5 | tr '[:upper:]' '[:lower:]'; }

# matches <written value>: is what find looks for in it? A whole shortcut, like
# <Ctrl><Alt>d, has to be one of its keys; anything else only has to be in it.
matches() {
  local have="${1,,}"
  if [[ $text == '<'* && $text != *'>' ]]; then
    [[ ",$have," == *",$wanted,"* ]]
  else
    [[ $have == *"$wanted"* ]]
  fi
}

# The ones added in GNOME Settings > Keyboard > Custom Shortcuts. None are stock.
show_custom() {
  local path name binding command shown=false
  for path in $(gsettings get $media custom-keybindings | tr -d "[],'" | sed 's/@as//'); do
    name="$(unquote "$(gsettings get "$media.custom-keybinding:$path" name)")"
    binding="$(unquote "$(gsettings get "$media.custom-keybinding:$path" binding)")"
    command="$(unquote "$(gsettings get "$media.custom-keybinding:$path" command)")"
    if [ "$mode" = find ] && ! matches "$(written "['$binding']")"; then continue; fi
    if ! $shown; then echo "Custom shortcuts"; shown=true; fi
    printf '  %s: %s  runs: %s\n' "$name" "$binding" "$command"
  done
  if $shown; then echo; fi
}

wanted=
[ "$mode" != find ] || wanted="$(written "['$text']")"

for schema in "${gnome_schemas[@]}"; do
  schema_rows "$schema" | show "$schema"
done
show_custom
while IFS=$'\t' read -r schema dir; do
  schema_rows "$schema" "$dir" | show "$schema"
done < <(extension_schemas)
if [ "$mode" != find ]; then
  related_rows | show "Related settings"
fi
