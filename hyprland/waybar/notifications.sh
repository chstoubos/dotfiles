#!/usr/bin/env bash
# Waybar: the bell. Passes on swaync's status and puts the count in the tooltip.
swaync-client -swb | sed -u -E '
  s/("text": "([0-9]+)".*"tooltip": ")[^"]*"/\1\2 notifications"/
  s/"tooltip": "0 notifications"/"tooltip": "No notifications"/
  s/"tooltip": "1 notifications"/"tooltip": "1 notification"/'
