#!/usr/bin/env bash
# The gear menu on the lock screen (see hyprlock.conf).
#   toggle          open or close the menu
#   show <text>     print <text> while the menu is open
#   run <action>    reboot or poweroff, only while the menu is open
state="${XDG_RUNTIME_DIR:-/tmp}/hyprlock-menu"
pid="$(pgrep -n -u "$UID" -x hyprlock)" || exit 0

# The file holds the pid of the lock screen it was opened on, so a menu left
# open doesn't show up the next time
is_open() { [ "$(cat "$state" 2>/dev/null)" = "$pid" ]; }

case "$1" in
  toggle)
    if is_open; then rm -f "$state"; else echo "$pid" > "$state"; fi
    kill -USR2 "$pid" # redraws the menu
    ;;
  show) if is_open; then echo "$2"; fi ;;
  run)
    is_open || exit 0
    case "$2" in reboot | poweroff) rm -f "$state"; systemctl "$2" ;; esac
    ;;
esac
