#!/usr/bin/env bash
# The message under the username on the lock screen (see hyprlock.conf).
#   lock-message.sh <fingerprint prompt> <fingerprint failure> <latest failure>
# "ready" and "reading" are set in hyprlock.conf, the other texts are hyprlock's own.
# Prints nothing when there is no fingerprint sensor and nothing went wrong.
prompt="$1" finger_fail="$2" last_fail="$3"

info()  { echo "$1"; }
error() { echo "<span foreground=\"#ea6962\">$1</span>"; }

# Can the sensor still be used? hyprlock gives up on it after a few wrong fingers.
finger=yes
case "$finger_fail" in *disabled* | *disconnected*) finger= ;; esac
[ -n "$prompt" ] || finger=

if [ -n "$finger" ]; then
  case "$prompt" in
    reading) info "Reading fingerprint…"; exit ;;
    *"too short"* | *"not centered"* | *"Remove your finger"* | *"retry fingerprint"*)
      error "Couldn't read your finger. Try again or type your password"; exit ;;
  esac
fi

case "$last_fail" in
  "" | Fingerprint*) ;;
  *"left to unlock"*) error "Too many wrong passwords ${last_fail//[<>&]/}"; exit ;;
  *) error "Wrong password. Try again${finger:+ or use your fingerprint}"; exit ;;
esac

if [ -n "$finger" ]; then
  case "$prompt" in
    ready) info "Type your password or touch the fingerprint sensor" ;;
    *) error "Fingerprint not recognized. Try again or type your password" ;;
  esac
elif [ -n "$finger_fail" ]; then
  error "Fingerprint isn't working. Type your password"
fi
