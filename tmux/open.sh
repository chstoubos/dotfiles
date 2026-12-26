#!/bin/sh
# Opens tmux in a new terminal, for the Super + Return shortcut. Picks up a
# session that isn't open anywhere (such as after closing its window), or
# starts a new one, so two terminals never show the same session.
free="$(tmux list-sessions -f '#{==:#{session_attached},0}' -F '#{session_id}' 2>/dev/null | head -n 1)"
if [ -n "$free" ]; then
  exec tmux attach-session -t "$free"
fi
exec tmux new-session
