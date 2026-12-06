#!/usr/bin/env bash
# Local stand-in for "push bags to a server": use a directory as the "remote".
set -euo pipefail
src="$(cd "$(dirname "$0")/../../sandbox/av_ws" && pwd)/bags/"
dst="$(mktemp -d)/server_bags/"
echo "dry run:"; rsync -avn --progress "$src" "$dst" | grep -v '^$'
echo "real:";    rsync -a "$src" "$dst" && ls "$dst"
echo "second run transfers nothing:"; rsync -a --stats "$src" "$dst" | grep "Number of regular files transferred"
