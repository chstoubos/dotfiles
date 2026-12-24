#!/usr/bin/env bash
# Waybar: Caps Lock indicator. Prints the state (on/off) each time it changes;
# style.css colors it.
# Reads the keyboards' Caps Lock lights, so it needs no special permissions.
leds="${1:-/sys/class/leds}"
icon=$'\U000F0632'
exec {idle}<> <(:)            # lets `read -t` wait without starting a process
last=
while :; do
  now=off
  for f in "$leds"/*::capslock/brightness; do
    read -r v 2>/dev/null < "$f" && [ "$v" != 0 ] && now=on
  done 2>/dev/null
  if [ "$now" != "$last" ]; then
    printf '{"text":"%s","class":"%s","tooltip":"Caps Lock is %s"}\n' "$icon" "$now" "$now" || exit
    last=$now
  fi
  read -rt 0.3 -u "$idle"
done
