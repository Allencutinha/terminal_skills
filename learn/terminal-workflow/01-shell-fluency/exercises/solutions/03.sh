#!/usr/bin/env bash
set -euo pipefail
for f in logs/*.log; do
  echo "$(basename "$f" .log) $(grep -c ERROR "$f")"
done | sort -k2 -rn | awk '{print $1 ": " $2}'
