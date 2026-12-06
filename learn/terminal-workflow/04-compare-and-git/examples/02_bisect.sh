#!/usr/bin/env bash
# Finds the commit that broke "stop for obstacle at 5 m" automatically.
set -euo pipefail
cd "$(dirname "$0")/../../sandbox/av_ws"
first=$(git rev-list --max-parents=0 HEAD)
git bisect start HEAD "$first" >/dev/null
git bisect run bash ../../04-compare-and-git/examples/test_planner.sh | grep -E "is the first bad commit|^    " || true
git bisect reset >/dev/null 2>&1
