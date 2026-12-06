#!/usr/bin/env bash
# Use bag_info.py's exit code in a script/CI step. Run from anywhere.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bag="$here/../../sandbox/av_ws/bags/drive_001.db3"
if python3 "$here/bag_info.py" "$bag" >/tmp/bag_report.txt; then
  echo "bag OK"
else
  echo "bag has dropouts:"; grep '!!' /tmp/bag_report.txt
fi
