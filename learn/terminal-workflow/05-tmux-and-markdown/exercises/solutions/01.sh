#!/usr/bin/env bash
# Extends dev_layout: adds a "sim" window (server + client panes) idempotently.
set -euo pipefail
name=av-demo
tmux has-session -t "$name" 2>/dev/null || tmux new-session -d -s "$name" -n code
if ! tmux list-windows -t "$name" -F '#{window_name}' | grep -qx sim; then
  server=$(tmux new-window -d -t "$name" -n sim -P -F '#{pane_id}')
  client=$(tmux split-window -h -t "$server" -P -F '#{pane_id}')
  tmux send-keys -t "$server" 'echo carla-server-here' C-m
  tmux send-keys -t "$client" 'echo carla-client-here' C-m
fi
tmux list-windows -t "$name" -F '#{window_name}: #{window_panes} panes'
[[ "${1:-}" == --keep ]] || tmux kill-session -t "$name"
