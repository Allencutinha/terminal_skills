#!/usr/bin/env bash
# Creates (or re-attaches to) a 3-pane AV dev session:
#   ┌──────────── editor ────────────┐
#   │ vim                            │
#   ├───────────────┬────────────────┤
#   │ build / run   │ logs (follow)  │
#   └───────────────┴────────────────┘
# Usage: dev_layout.sh [workspace_dir] [--detach]
set -euo pipefail
ws="${1:-.}"; ws="$(cd "$ws" && pwd)"
name="av-$(basename "$ws")"
if ! tmux has-session -t "$name" 2>/dev/null; then
  # Use pane ids (%N) so the script works whatever your base-index settings are.
  editor=$(tmux new-session -d -s "$name" -c "$ws" -n code -P -F '#{pane_id}')
  build=$(tmux split-window -v -l 30% -t "$editor" -c "$ws" -P -F '#{pane_id}')
  logs=$(tmux split-window -h -t "$build" -c "$ws" -P -F '#{pane_id}')
  tmux send-keys -t "$editor" 'vim .' C-m
  tmux send-keys -t "$build" 'echo "build/run here"' C-m
  tmux send-keys -t "$logs" 'tail -F logs/*.log' C-m
  tmux select-pane -t "$editor"
fi
[[ "${2:-}" == "--detach" ]] || tmux attach -t "$name"
