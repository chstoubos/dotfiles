#!/usr/bin/env bash
# Locks the screen. hyprlock only takes fixed sizes, so this scales the ones in
# hyprlock.conf (made for a 4K screen) to the height of each monitor.
pidof hyprlock > /dev/null && exit 0

conf="$HOME/.config/hypr/hyprlock.conf"
out="$XDG_RUNTIME_DIR/hyprlock.conf"

# "name height" for each monitor; height is the width when it's rotated
monitors="$(hyprctl monitors | awk '
  /^Monitor /            { name = $2 }
  /^\t[0-9]+x[0-9]+@/    { split($1, m, /[x@]/) }
  /^\ttransform:/        { print name, ($2 % 2 ? m[1] : m[2]) }')"

# Everything before the first "image {" is shared; the rest is repeated for each
# monitor with its own sizes. Like the login screen, it never goes below 1080p size.
scale() {
  awk -v name="$1" -v height="$2" '
    BEGIN { s = height / 2160; if (s < 0.5) s = 0.5 }
    /^image \{/ { found = 1 }
    !found { next }
    /^    monitor =/ { print "    monitor = " name; next }
    /^    (size|position|font_size|outline_thickness|rounding) =/ {
      n = split(substr($0, index($0, "=") + 1), v, ",")
      printf "    %s = ", $1
      for (i = 1; i <= n; i++) printf "%s%.0f", (i > 1 ? ", " : ""), v[i] * s
      print ""; next
    }
    { print }' "$conf"
}

if [ -n "$monitors" ] && {
  sed '/^image {/,$d' "$conf"
  while read -r name height; do scale "$name" "$height"; done <<< "$monitors"
} > "$out"; then
  exec hyprlock -c "$out"
fi
exec hyprlock # couldn't scale it: lock anyway
